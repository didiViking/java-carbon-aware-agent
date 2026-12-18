
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(cd "$DEMO_DIR/.." && pwd)"
STACK_DIR="${VICTORIASTACK_DIR:-$HOME/VictoriaStack/deployment}"

ERRORS=0

pass() {
    printf '[OK] %s\n' "$1"
}

fail() {
    printf '[FAIL] %s\n' "$1"
    ERRORS=$((ERRORS + 1))
}

check_command() {
    if command -v "$1" >/dev/null 2>&1; then
        pass "$1 available"
    else
        fail "$1 not found"
    fi
}

check_file() {
    if [[ -f "$1" ]]; then
        pass "$1"
    else
        fail "Missing: $1"
    fi
}

echo "========================================"
echo " Java Carbon-Aware Agent - Preflight"
echo "========================================"

echo
echo "1. Operating system and architecture"

[[ "$(uname -s)" == "Darwin" ]] && pass "macOS" || fail "macOS required"
[[ "$(uname -m)" == "arm64" ]] && pass "Apple Silicon" || fail "ARM64 required"

echo
echo "2. Required tools"

for cmd in docker kubectl helm java mvn python3 curl git zip powermetrics shasum; do
    check_command "$cmd"
done

echo
echo "3. Version manifest"

VERSION_FILE="$LAB_DIR/versions.env"
IMAGE_LOCK="$LAB_DIR/kubernetes/images.lock"

check_file "$VERSION_FILE"
check_file "$IMAGE_LOCK"

if [[ -f "$VERSION_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$VERSION_FILE"
    pass "Version manifest loaded"

    [[ "$KEPLER_VERSION" == "0.14.3" ]] \
        && pass "Kepler version pinned" \
        || fail "Unexpected Kepler version"

    [[ "$KEPLER_CHART_VERSION" == "0.14.3" ]] \
        && pass "Kepler chart version pinned" \
        || fail "Unexpected Kepler chart version"
fi

echo
echo "4. OrbStack"

if docker --context orbstack info >/dev/null 2>&1; then
    pass "OrbStack reachable"
else
    fail "OrbStack unavailable"
fi

if kubectl --context orbstack \
    --request-timeout=5s get nodes >/dev/null 2>&1; then
    pass "Kubernetes reachable"
else
    fail "Kubernetes unavailable"
fi

echo
echo "5. VictoriaStack configuration"

check_file "$STACK_DIR/otel-single-node-local.yml"
check_file "$STACK_DIR/config/otelcollector/config-local.yml"
check_file "$STACK_DIR/config/vmauth/single-node.yml"

echo
echo "6. Kepler dependencies"

KEPLER_CHART="$LAB_DIR/kubernetes/charts/kepler-helm-0.14.3.tgz"
KEPLER_IMAGE="quay.io/sustainable_computing_io/kepler:v0.14.3"

check_file "$KEPLER_CHART"

if [[ -f "$KEPLER_CHART" && -f "$IMAGE_LOCK" ]]; then

    ACTUAL_SHA="$(shasum -a 256 "$KEPLER_CHART" | awk '{print $1}')"

    EXPECTED_SHA="$(awk '
        /kepler-helm-0.14.3.tgz/ {
            for (i=1; i<=NF; i++) {
                if ($i ~ /^SHA256=/) {
                    sub(/^SHA256=/, "", $i)
                    print $i
                }
            }
        }
    ' "$IMAGE_LOCK")"

    if [[ -n "$EXPECTED_SHA" && "$ACTUAL_SHA" == "$EXPECTED_SHA" ]]; then
        pass "Kepler chart checksum verified"
    else
        fail "Kepler chart checksum mismatch"
    fi

    CHART_VERSION="$(helm show chart "$KEPLER_CHART" |
        awk '$1 == "version:" {print $2}')"

    [[ "$CHART_VERSION" == "$KEPLER_CHART_VERSION" ]] \
        && pass "Kepler chart version verified" \
        || fail "Kepler chart version mismatch"

fi

if docker --context orbstack image inspect \
    "$KEPLER_IMAGE" >/dev/null 2>&1; then
    pass "Kepler image available"
else
    fail "Kepler image unavailable"
fi

echo
echo "7. Java application"

check_file "$LAB_DIR/java-app/pom.xml"
check_file "$LAB_DIR/java-app/Dockerfile"
check_file "$LAB_DIR/java-app/agents/opentelemetry-javaagent.jar"
check_file "$LAB_DIR/java-app/agents/retit-extension.jar"

JAVA_IMAGE="carbon-aware-java:0.1.0"

if docker --context orbstack image inspect \
    "$JAVA_IMAGE" >/dev/null 2>&1; then

    ACTUAL_ID="$(docker --context orbstack image inspect \
        "$JAVA_IMAGE" --format '{{.Id}}')"

    EXPECTED_ID="$(awk '
        /carbon-aware-java:0.1.0/ {
            for (i=1; i<=NF; i++) {
                if ($i ~ /^LOCAL_IMAGE_ID=/) {
                    sub(/^LOCAL_IMAGE_ID=/, "", $i)
                    print $i
                }
            }
        }
    ' "$IMAGE_LOCK")"

    if [[ -n "$EXPECTED_ID" && "$ACTUAL_ID" == "$EXPECTED_ID" ]]; then
        pass "Java image ID verified"
    else
        fail "Java image ID differs from reference"
    fi

else
    fail "Java image unavailable"
fi

echo
echo "8. Kubernetes manifests"

check_file "$LAB_DIR/kubernetes/java-app.yaml"
check_file "$LAB_DIR/kubernetes/kepler-values.yaml"
check_file "$LAB_DIR/kubernetes/vmagent.yaml"

echo
echo "9. Telemetry and experiments"

check_file "$LAB_DIR/power-metrics/power_collector.py"
check_file "$LAB_DIR/carbon-intensity/carbon_publisher.py"
check_file "$LAB_DIR/carbon-intensity/data/carbon_scenarios.csv"
check_file "$LAB_DIR/experiments/generate_dataset.py"
check_file "$LAB_DIR/experiments/run_workload.py"
check_file "$LAB_DIR/experiments/collect_telemetry.py"
check_file "$LAB_DIR/experiments/data/transactions-10000-seed42.json"

echo
echo "10. AI integration"

if [[ -x "$LAB_DIR/mcp/mcp-victoriametrics" ]]; then
    pass "MCP executable available"
else
    fail "MCP executable missing"
fi

check_file "$LAB_DIR/skills/carbon-aware-java/SKILL.md"
check_file "$LAB_DIR/skills/carbon-aware-java/agents/openai.yaml"

if [[ -d "/Applications/Claude.app" ]]; then
    pass "Claude Desktop installed"
else
    fail "Claude Desktop unavailable"
fi

echo
echo "11. Background workload"

if kubectl --context orbstack \
    --request-timeout=5s get pod cpu-test \
    -n green-java >/dev/null 2>&1; then
    fail "cpu-test pod still present"
else
    pass "No background CPU test workload"
fi

echo
echo "========================================"

if [[ "$ERRORS" -eq 0 ]]; then
    echo "PREFLIGHT PASSED"
    echo "Reference dependencies verified."
    exit 0
else
    echo "PREFLIGHT FAILED: $ERRORS issue(s)"
    exit 1
fi
