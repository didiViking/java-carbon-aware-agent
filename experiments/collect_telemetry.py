
import argparse
import json
import math
import urllib.parse
import urllib.request
from datetime import datetime
from pathlib import Path

VM_URL = "http://127.0.0.1:8428/api/v1/query"

ENV = r'deployment\.environment\.name="kubernetes"'
SERVICE = r'service\.name="carbon-aware-java"'
HOST = 'source="powermetrics",scope="host",host="apple-m4"'

LOOKBACK = "5s"


def query_vm(query, timestamp):
    params = urllib.parse.urlencode({
        "query": query,
        "time": timestamp,
        "nocache": "1",
    })

    with urllib.request.urlopen(
        f"{VM_URL}?{params}", timeout=15
    ) as response:
        data = json.load(response)

    if data["status"] != "success":
        raise RuntimeError(data)

    return data["data"]["result"]


def query_value(query, timestamp):
    result = query_vm(query, timestamp)

    if len(result) != 1:
        return None

    value = float(result[0]["value"][1])

    return value if math.isfinite(value) else None


def counter_delta(selector, start, end):
    query = f"last_over_time({selector}[{LOOKBACK}])"

    before = query_vm(query, start)
    after = query_vm(query, end)

    def series_map(results):
        return {
            tuple(sorted(series["metric"].items())):
                float(series["value"][1])
            for series in results
        }

    before_values = series_map(before)
    after_values = series_map(after)

    if not before_values or not after_values:
        print("Counter samples unavailable")
        return None

    if before_values.keys() != after_values.keys():
        print("Counter series changed during measurement")
        return None

    deltas = []

    for key, initial in before_values.items():
        final = after_values[key]

        if not math.isfinite(initial) or not math.isfinite(final):
            return None

        if final < initial:
            print("Possible counter reset detected")
            return None

        deltas.append(final - initial)

    print(
        f"Counter snapshots: "
        f"{sum(before_values.values())} -> "
        f"{sum(after_values.values())}"
    )

    return sum(deltas)


def divide(value, denominator):
    if value is None or not denominator:
        return None

    return value / denominator


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("result_file", type=Path)
    args = parser.parse_args()

    result = json.loads(args.result_file.read_text())

    start = datetime.fromisoformat(
        result["started_at"]
    ).timestamp()

    end = datetime.fromisoformat(
        result["ended_at"]
    ).timestamp()

    telemetry_end = datetime.fromisoformat(
        result["telemetry_ready_at"]
    ).timestamp()

    duration = math.ceil(end - start)
    window = f"{duration}s"

    route = (
        r'http\.route="/api/report/'
        + result["mode"] + '"'
    )

    filters = f"{ENV},{SERVICE},{route}"
    process_filters = f"{ENV},{SERVICE}"

    # Request-scoped cumulative counters.
    # Exclude warm-up and include the final export.

    counter_queries = {
        "http_requests": (
            '{__name__="http.server.request.duration_count",'
            + filters + '}'
        ),
        "retit_cpu_ms": (
            '{__name__="io.retit.resource.demand.cpu.ms",'
            + filters + '}'
        ),
        "retit_allocated_bytes": (
            '{__name__="io.retit.resource.demand.memory.bytes",'
            + filters + '}'
        ),
    }

    telemetry = {}

    for name, selector in counter_queries.items():
        print(f"\nCollecting {name}")

        telemetry[name] = counter_delta(
            selector, start, telemetry_end
        )

        print(f"{name}: {telemetry[name]}")

    # Process CPU and host energy.
    # Use the actual workload window.

    print("\nCollecting JVM process CPU")

    telemetry["jvm_process_cpu_ms"] = counter_delta(
        '{__name__="io.retit.emissions.java.process.cpu.time",'
        + process_filters + '}',
        start,
        end,
    )

    print("\nCollecting host CPU energy")

    energy_joules = counter_delta(
        f"macos_cpu_energy_joules_total{{{HOST}}}",
        start,
        end,
    )

    # Zero energy during an active workload is invalid.

    if energy_joules is not None and energy_joules <= 0:
        print("Invalid host energy measurement")
        energy_joules = None

    telemetry["host_cpu_energy_joules"] = energy_joules

    telemetry["host_cpu_average_power_watts"] = query_value(
        f"avg_over_time("
        f"macos_cpu_power_watts{{{HOST}}}[{window}])",
        end,
    )

    # Validate request accounting.

    requests = telemetry["http_requests"]

    request_count_match = (
        requests is not None
        and requests == result["successful_requests"]
        and result["failed_requests"] == 0
    )

    telemetry["request_count_match"] = request_count_match

    telemetry["retit_cpu_ms_per_request"] = (
        divide(telemetry["retit_cpu_ms"], requests)
        if request_count_match else None
    )

    allocated_per_request = (
        divide(telemetry["retit_allocated_bytes"], requests)
        if request_count_match else None
    )

    telemetry["retit_allocated_mib_per_request"] = divide(
        allocated_per_request,
        1024 * 1024,
    )

    telemetry["host_cpu_energy_joules_per_transaction"] = (
        divide(
            energy_joules,
            result["transactions_processed"],
        )
        if request_count_match else None
    )

    energy_kwh = divide(energy_joules, 3600000)

    telemetry["host_cpu_energy_kwh"] = energy_kwh

    # Synthetic carbon intensity scenarios.

    scenarios = query_vm(
        "carbon_intensity_gco2e_per_kwh", end
    )

    carbon = {}

    for series in scenarios:
        scenario = series["metric"]["scenario"]
        intensity = float(series["value"][1])

        carbon[scenario] = {
            "carbon_intensity_gco2e_per_kwh": intensity,
            "source": series["metric"].get("source", "unknown"),
            "estimated_host_cpu_emissions_gco2e": (
                energy_kwh * intensity
                if energy_kwh is not None else None
            ),
        }

    result["telemetry"] = telemetry
    result["carbon_scenarios"] = carbon
    result["telemetry_window_seconds"] = round(end - start, 3)
    result["counter_snapshot_lookback"] = LOOKBACK

    result["telemetry_status"] = (
        "request_count_validated"
        if request_count_match
        else "request_count_mismatch"
    )

    result["energy_measurement_scope"] = "host_cpu"

    result["energy_measurement_status"] = (
        "approximate"
        if energy_kwh is not None else "unavailable"
    )

    result["energy_measurement_source"] = "powermetrics"

    output = args.result_file.with_suffix(".enriched.json")

    output.write_text(json.dumps(result, indent=2) + "\n")

    print("\n" + json.dumps(result, indent=2))
    print(f"\nEnriched results saved: {output}")


if __name__ == "__main__":
    main()

