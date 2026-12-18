
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_DIR="$DEMO_DIR/runtime/pids"

ERRORS=0

pass() {
    printf '[OK] %s\n' "$1"
}

fail() {
    printf '[FAIL] %s\n' "$1"
    ERRORS=$((ERRORS + 1))
}

check_endpoint() {
    local name="$1"
    local url="$2"

    if curl -fsS --max-time 5 "$url" >/dev/null 2>&1; then
        pass "$name reachable"
    else
        fail "$name unavailable"
    fi
}

check_process() {
    local name="$1"
    local pattern="$2"
    local file="$PID_DIR/$name.pid"
    local pid
    local command

    if [[ ! -f "$file" ]]; then
        fail "$name PID file missing"
        return
    fi

    pid="$(cat "$file")"

    command="$(ps -p "$pid" -o command= 2>/dev/null || true)"

    if [[ -n "$command" && "$command" == *"$pattern"* ]]; then
        pass "$name running (PID $pid)"
    else
        fail "$name process missing or PID mismatch"
    fi
}

check_metric() {
    local name="$1"
    local query="$2"
    local expected="$3"
    local max_age="$4"
    local response
    local details

    if ! response="$(curl -fsSG --max-time 10 \
        http://127.0.0.1:8428/api/v1/query \
        --data-urlencode "query=$query" \
        --data-urlencode 'nocache=1')"; then

        fail "$name query failed"
        return
    fi

    if details="$(printf '%s' "$response" | python3 -c '
import json
import math
import sys

expected = int(sys.argv[1])
max_age = float(sys.argv[2])

data = json.load(sys.stdin)

if data.get("status") != "success":
    sys.exit("Query unsuccessful")

results = data["data"]["result"]

if len(results) != expected:
    sys.exit(
        f"Expected {expected} series, found {len(results)}"
    )

ages = [float(item["value"][1]) for item in results]

if any(not math.isfinite(age) for age in ages):
    sys.exit("Invalid sample age")

if any(age < -5 or age > max_age for age in ages):
    sys.exit(f"Unexpected sample ages: {ages}")

print(
    f"{len(results)} series, "
    f"oldest sample {max(ages):.1f}s"
)
' "$expected" "$max_age" 2>&1)"; then

        pass "$name: $details"

    else

        fail "$name: $details"
    fi
}

check_kepler_up() {
    local response

    if ! response="$(curl -fsSG --max-time 10 \
        http://127.0.0.1:8428/api/v1/query \
        --data-urlencode 'query=up{job="kepler"}' \
        --data-urlencode 'nocache=1')"; then

        fail "Kepler scrape status query failed"
        return
    fi

    if printf '%s' "$response" | python3 -c '
import json
import sys

data = json.load(sys.stdin)

if data.get("status") != "success":
    sys.exit(1)

results = data["data"]["result"]

if len(results) != 1:
    sys.exit(1)

if float(results[0]["value"][1]) != 1:
    sys.exit(1)
'; then

        pass "Kepler scrape successful (up=1)"

    else

        fail "Kepler scrape unsuccessful"
    fi
}

echo "========================================"
echo " Java Carbon-Aware Agent - Status"
echo "========================================"

echo
echo "1. Service endpoints"

check_endpoint "VictoriaMetrics" \
    http://127.0.0.1:8428/health

check_endpoint "VMAuth" \
    http://127.0.0.1:8427/health

check_endpoint "VictoriaLogs" \
    http://127.0.0.1:9428/health

check_endpoint "VictoriaTraces" \
    http://127.0.0.1:10428/health

check_endpoint "Java application" \
    http://127.0.0.1:8080/health

echo
echo "2. Kubernetes workloads"

if kubectl --context orbstack -n green-java \
    rollout status deployment/carbon-aware-java \
    --timeout=10s >/dev/null 2>&1; then
    pass "Java deployment ready"
else
    fail "Java deployment unavailable"
fi

if kubectl --context orbstack -n kepler \
    rollout status daemonset/kepler \
    --timeout=10s >/dev/null 2>&1; then
    pass "Kepler ready"
else
    fail "Kepler unavailable"
fi

if kubectl --context orbstack -n kepler \
    rollout status deployment/vmagent \
    --timeout=10s >/dev/null 2>&1; then
    pass "vmagent ready"
else
    fail "vmagent unavailable"
fi

echo
echo "3. Managed processes"

check_process "power" "power_collector.py"
check_process "carbon" "carbon_publisher.py"
check_process "port-forward" "port-forward"

echo
echo "4. Telemetry freshness"

check_metric "Host CPU power" \
    'time() - timestamp(macos_cpu_power_watts{source="powermetrics"})' \
    1 10

check_metric "Host CPU energy" \
    'time() - timestamp(macos_cpu_energy_joules_total{source="powermetrics"})' \
    1 10

check_metric "Synthetic carbon intensity" \
    'time() - timestamp(carbon_intensity_gco2e_per_kwh{source="synthetic"})' \
    4 45

check_metric "Kepler scrape freshness" \
    'time() - timestamp(up{job="kepler"})' \
    1 45

check_kepler_up

echo
echo "5. Current telemetry values"

python3 - <<'PY'
import json
import urllib.parse
import urllib.request

queries = {
    "Host CPU power (W)": "macos_cpu_power_watts",
    "Host CPU energy (J)": "macos_cpu_energy_joules_total",
    "Carbon intensity (gCO2e/kWh)":
        'carbon_intensity_gco2e_per_kwh{source="synthetic"}',
}

for name, query in queries.items():
    url = (
        "http://127.0.0.1:8428/api/v1/query?"
        + urllib.parse.urlencode({
            "query": query,
            "nocache": "1",
        })
    )

    try:
        with urllib.request.urlopen(url, timeout=5) as response:
            result = json.load(response)["data"]["result"]

        for item in result:
            scenario = item["metric"].get("scenario", "")
            value = float(item["value"][1])

            print(f"{name} {scenario}: {value:.3f}")

    except Exception as error:
        print(f"{name}: unavailable ({error})")
PY

echo
echo "========================================"

if [[ "$ERRORS" -eq 0 ]]; then
    echo "DEMO INFRASTRUCTURE READY"
    echo "MCP and skill activation require separate validation."
    exit 0
else
    echo "DEMO NOT READY: $ERRORS issue(s)"
    exit 1
fi
