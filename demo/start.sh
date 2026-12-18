
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(cd "$DEMO_DIR/.." && pwd)"
STACK_DIR="${VICTORIASTACK_DIR:-$HOME/VictoriaStack/deployment}"

RUNTIME_DIR="$DEMO_DIR/runtime"
LOG_DIR="$RUNTIME_DIR/logs"
PID_DIR="$RUNTIME_DIR/pids"

PYTHON="$(command -v python3)"
KEPLER_CHART="$LAB_DIR/kubernetes/charts/kepler-helm-0.14.3.tgz"
KEPLER_IMAGE="quay.io/sustainable_computing_io/kepler:v0.14.3"

mkdir -p "$LOG_DIR" "$PID_DIR"

echo "========================================"
echo " Java Carbon-Aware Agent - Startup"
echo "========================================"

"$DEMO_DIR/preflight.sh"

echo
echo "1. Administrator authorization"
sudo -v

echo
echo "2. Starting VictoriaStack"

(
    cd "$STACK_DIR"
    docker --context orbstack compose \
        -f otel-single-node-local.yml up -d
)

echo
echo "3. Waiting for VictoriaMetrics"

READY=0

for attempt in $(seq 1 30); do
    if curl -fsS --max-time 2 \
        http://127.0.0.1:8428/health >/dev/null 2>&1; then
        READY=1
        break
    fi
    sleep 2
done

if [[ "$READY" -ne 1 ]]; then
    echo "[FAIL] VictoriaMetrics unavailable"
    exit 1
fi

echo "[OK] VictoriaMetrics ready"

echo
echo "4. Installing Kepler from local chart"

helm upgrade --install kepler "$KEPLER_CHART" \
    --namespace kepler \
    --create-namespace \
    --kube-context orbstack \
    -f "$LAB_DIR/kubernetes/kepler-values.yaml" \
    --wait --timeout=120s

echo
echo "5. Restoring vmagent"

kubectl --context orbstack apply \
    -f "$LAB_DIR/kubernetes/vmagent.yaml"

kubectl --context orbstack -n kepler \
    scale deployment/vmagent --replicas=1

kubectl --context orbstack -n kepler \
    rollout status daemonset/kepler --timeout=120s

kubectl --context orbstack -n kepler \
    rollout status deployment/vmagent --timeout=120s

echo
echo "6. Preparing Java application image"

if ! docker --context orbstack image inspect \
    carbon-aware-java:0.1.0 >/dev/null 2>&1; then

    (
        cd "$LAB_DIR/java-app"

        mvn clean package

        docker --context orbstack build \
            --platform linux/arm64 \
            -t carbon-aware-java:0.1.0 .
    )
else
    echo "[OK] Java application image available"
fi

echo
echo "7. Restoring Java application"

kubectl --context orbstack create namespace green-java \
    --dry-run=client -o yaml |
    kubectl --context orbstack apply -f -

if ! kubectl --context orbstack -n green-java \
    get deployment carbon-aware-java >/dev/null 2>&1; then

    kubectl --context orbstack apply \
        -f "$LAB_DIR/kubernetes/java-app.yaml"
fi

kubectl --context orbstack -n green-java \
    set env deployment/carbon-aware-java \
    OTEL_METRIC_EXPORT_INTERVAL=1000

kubectl --context orbstack -n green-java \
    scale deployment/carbon-aware-java --replicas=1

kubectl --context orbstack -n green-java \
    rollout status deployment/carbon-aware-java \
    --timeout=120s

echo
echo "8. Starting application port forwarding"

if ! curl -fsS --max-time 2 \
    http://127.0.0.1:8080/health >/dev/null 2>&1; then

    nohup kubectl --context orbstack -n green-java \
        port-forward svc/carbon-aware-java 8080:8080 \
        > "$LOG_DIR/port-forward.log" 2>&1 < /dev/null &

    echo "$!" > "$PID_DIR/port-forward.pid"
else
    echo "[OK] Application endpoint already available"
fi

echo
echo "9. Starting host power collector"

if ! pgrep -f '[Pp]ython.*power_collector\.py' >/dev/null; then

    (
        cd "$LAB_DIR/power-metrics"

        sudo -n /bin/sh -c '
            echo "$$" > "$1"
            exec nohup "$2" -u power_collector.py
        ' sh "$PID_DIR/power.pid" "$PYTHON"

    ) > "$LOG_DIR/power.log" 2>&1 < /dev/null &

    echo "[OK] Power collector launched"
else
    echo "[OK] Power collector already running"
fi

echo
echo "10. Starting carbon intensity publisher"

if ! pgrep -f '[Pp]ython.*carbon_publisher\.py' >/dev/null; then

    (
        cd "$LAB_DIR/carbon-intensity"
        exec nohup "$PYTHON" -u carbon_publisher.py
    ) > "$LOG_DIR/carbon.log" 2>&1 < /dev/null &

    echo "$!" > "$PID_DIR/carbon.pid"
else
    echo "[OK] Carbon publisher already running"
fi

echo
echo "11. Preparing experimental dataset"

(
    cd "$LAB_DIR/experiments"

    if [[ ! -f data/transactions-10000-seed42.json ]]; then
        "$PYTHON" generate_dataset.py --count 10000 --seed 42
    else
        echo "[OK] Experimental dataset available"
    fi
)

echo
echo "12. Waiting for telemetry"

sleep 20

curl -fsS http://127.0.0.1:8080/health

echo
echo
echo "========================================"
echo " STARTUP COMPLETE"
echo "========================================"

echo
echo "VictoriaMetrics: http://127.0.0.1:8428/vmui/"
echo "Java application: http://127.0.0.1:8080"
echo "Runtime logs: $LOG_DIR"
echo "Process IDs: $PID_DIR"
