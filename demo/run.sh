
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(cd "$DEMO_DIR/.." && pwd)"
EXPERIMENT_DIR="$LAB_DIR/experiments"

RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)"
RUN_DIR="$DEMO_DIR/runtime/runs/$RUN_ID"

COUNT=10000
SEED=42
REQUESTS=1000
WARMUP=30
EXPORT_WAIT=15

mkdir -p "$RUN_DIR"

echo "========================================"
echo " Java Carbon-Aware Agent - Live Demo"
echo "========================================"
echo
echo "Run ID: $RUN_ID"
echo "Transactions per request: $COUNT"
echo "Requests per implementation: $REQUESTS"
echo "Dataset seed: $SEED"
echo "Warm-up: ${WARMUP}s"
echo

"$DEMO_DIR/status.sh"

cd "$EXPERIMENT_DIR"

run_experiment() {
    local mode="$1"
    local raw_file
    local enriched_file

    echo
    echo "========================================"
    echo " Running $mode implementation"
    echo "========================================"

    python3 -u run_workload.py \
        --mode "$mode" \
        --count "$COUNT" \
        --seed "$SEED" \
        --warmup "$WARMUP" \
        --requests "$REQUESTS" \
        | tee "$RUN_DIR/$mode-workload.log"

    raw_file="$(sed -n 's/^Results saved: //p' \
        "$RUN_DIR/$mode-workload.log" | tail -n 1)"

    if [[ -z "$raw_file" || ! -f "$raw_file" ]]; then
        echo "[FAIL] Workload result file not found"
        exit 1
    fi

    echo
    echo "Waiting ${EXPORT_WAIT}s for telemetry delivery"

    sleep "$EXPORT_WAIT"

    python3 -u collect_telemetry.py "$raw_file" \
        | tee "$RUN_DIR/$mode-telemetry.log"

    enriched_file="${raw_file%.json}.enriched.json"

    if [[ ! -f "$enriched_file" ]]; then
        echo "[FAIL] Enriched result file not found"
        exit 1
    fi

    cp "$raw_file" "$RUN_DIR/$mode.json"

    cp "$enriched_file" "$RUN_DIR/$mode.enriched.json"

    python3 - "$RUN_DIR/$mode.enriched.json" "$REQUESTS" <<'PY'
import json
import math
import sys

from pathlib import Path

result = json.loads(Path(sys.argv[1]).read_text())
expected = int(sys.argv[2])
telemetry = result["telemetry"]

if not result["experiment_valid"]:
    sys.exit("[FAIL] Experiment invalid")

if result["successful_requests"] != expected:
    sys.exit("[FAIL] Unexpected successful request count")

if result["failed_requests"] != 0:
    sys.exit("[FAIL] Request failures detected")

if not telemetry["request_count_match"]:
    sys.exit("[FAIL] Telemetry request count mismatch")

required = [
    "retit_cpu_ms_per_request",
    "retit_allocated_mib_per_request",
    "jvm_process_cpu_ms",
    "host_cpu_energy_joules",
]

for metric in required:
    value = telemetry.get(metric)

    if value is None or not math.isfinite(value) or value <= 0:
        sys.exit(f"[FAIL] Invalid telemetry: {metric}")

scenarios = result["carbon_scenarios"]

expected_scenarios = {
    "low_carbon": 50,
    "medium_carbon": 250,
    "high_carbon": 500,
    "very_high_carbon": 800,
}

if set(scenarios) != set(expected_scenarios):
    sys.exit("[FAIL] Unexpected carbon scenarios")

for name, intensity in expected_scenarios.items():
    scenario = scenarios[name]

    if scenario["source"] != "synthetic":
        sys.exit(f"[FAIL] Unexpected carbon source: {name}")

    if scenario["carbon_intensity_gco2e_per_kwh"] != intensity:
        sys.exit(f"[FAIL] Unexpected carbon intensity: {name}")

print("[OK] Workload and telemetry validated")
PY

    echo "[OK] $mode experiment completed"
}

run_experiment baseline

echo
echo "Waiting 15s before the optimized workload"

sleep 15

run_experiment optimized

echo
echo "========================================"
echo " Experiment comparison"
echo "========================================"

python3 - "$RUN_DIR" <<'PY'
import json
import sys

from pathlib import Path

directory = Path(sys.argv[1])

baseline = json.loads(
    (directory / "baseline.enriched.json").read_text()
)

optimized = json.loads(
    (directory / "optimized.enriched.json").read_text()
)

def compare(label, before, after):
    change = (after - before) / before * 100 if before else 0

    print(
        f"{label:<32}"
        f"{before:>12.3f}"
        f"{after:>12.3f}"
        f"{change:>11.1f}%"
    )

print()
print(
    f"{'Metric':<32}"
    f"{'Baseline':>12}"
    f"{'Optimized':>12}"
    f"{'Change':>12}"
)

print("-" * 68)

compare(
    "Requests per second",
    baseline["requests_per_second"],
    optimized["requests_per_second"],
)

compare(
    "Mean latency (ms)",
    baseline["mean_latency_ms"],
    optimized["mean_latency_ms"],
)

compare(
    "P95 latency (ms)",
    baseline["p95_latency_ms"],
    optimized["p95_latency_ms"],
)

bt = baseline["telemetry"]
ot = optimized["telemetry"]

compare(
    "RETIT CPU (ms/request)",
    bt["retit_cpu_ms_per_request"],
    ot["retit_cpu_ms_per_request"],
)

compare(
    "Heap allocated (MiB/request)",
    bt["retit_allocated_mib_per_request"],
    ot["retit_allocated_mib_per_request"],
)

compare(
    "JVM process CPU (s)",
    bt["jvm_process_cpu_ms"] / 1000,
    ot["jvm_process_cpu_ms"] / 1000,
)

compare(
    "Host CPU energy (J)",
    bt["host_cpu_energy_joules"],
    ot["host_cpu_energy_joules"],
)

print()
print("Measurement windows (UTC)")
print("-" * 68)

for result in (baseline, optimized):
    print()
    print(result["mode"].upper())
    print("Started:         ", result["started_at"])
    print("Ended:           ", result["ended_at"])
    print("Telemetry ready: ", result["telemetry_ready_at"])

print()
print("Measurement boundaries:")
print("- RETIT: request-scoped CPU and heap allocation")
print("- JVM CPU: application process")
print("- powermetrics: host CPU energy estimate")
print("- Kepler energy: simulated")
print("- Carbon intensity: synthetic")
print("- No application-specific carbon footprint or full SCI score")
PY

echo
echo "========================================"
echo " DEMO WORKLOAD COMPLETED"
echo "========================================"

echo
echo "Results directory:"
echo "$RUN_DIR"

echo
echo "Next: AI agent investigation via MCP."
