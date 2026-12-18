
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STACK_DIR="${VICTORIASTACK_DIR:-$HOME/VictoriaStack/deployment}"
PID_DIR="$DEMO_DIR/runtime/pids"

echo "========================================"
echo " Java Carbon-Aware Agent - Shutdown"
echo "========================================"

sudo -v

wait_for_exit() {
    local pid="$1"

    for ((i=0; i<10; i++)); do
        if ! ps -p "$pid" -o pid= >/dev/null 2>&1; then
            return 0
        fi

        sleep 1
    done

    return 1
}

stop_process() {
    local name="$1"
    local expected="$2"
    local privileged="$3"
    local pid_file="$PID_DIR/$name.pid"
    local pid
    local command
    local child
    local child_command

    if [[ ! -f "$pid_file" ]]; then
        echo "[SKIP] No PID file for $name"
        return
    fi

    pid="$(cat "$pid_file")"

    if [[ ! "$pid" =~ ^[0-9]+$ ]] || [[ "$pid" -le 1 ]]; then
        echo "[FAIL] Invalid PID for $name"
        exit 1
    fi

    command="$(ps -p "$pid" -o command= || true)"

    if [[ -z "$command" ]]; then

        echo "[OK] $name already stopped"

    elif [[ "$command" != *"$expected"* ]]; then

        echo "[FAIL] PID $pid does not match $name"
        exit 1

    else

        echo "Stopping $name (PID $pid)"

        if [[ "$name" == "power" ]]; then

            for child in $(pgrep -P "$pid" || true); do

                child_command="$(ps -p "$child" -o command= || true)"

                if [[ "$child_command" == *powermetrics* &&
                      "$child_command" == *cpu_power* ]]; then

                    echo "Stopping powermetrics child (PID $child)"

                    sudo kill -TERM "$child"

                    if ! wait_for_exit "$child"; then
                        echo "[FAIL] powermetrics did not stop"
                        exit 1
                    fi

                fi

            done

            if ! wait_for_exit "$pid"; then

                echo "Terminating remaining power collector"

                sudo kill -TERM "$pid"

            fi

        else

            kill -TERM "$pid"

        fi

        if ! wait_for_exit "$pid"; then
            echo "[FAIL] $name did not stop"
            exit 1
        fi

        echo "[OK] $name stopped"

    fi

    if [[ "$privileged" == "yes" ]]; then
        sudo rm -f "$pid_file"
    else
        rm -f "$pid_file"
    fi
}

echo
echo "1. Stop managed telemetry processes"

stop_process power "power_collector.py" yes
stop_process carbon "carbon_publisher.py" no
stop_process port-forward "port-forward" no

echo
echo "2. Verify power collector shutdown"

if pgrep -fl 'powermetrics.*cpu_power'; then
    echo "[FAIL] A powermetrics process is still running"
    echo "Inspect it before continuing."
    exit 1
fi

echo "[OK] No remaining CPU power sampler"

echo
echo "3. Stop Java application"

kubectl --context orbstack \
    -n green-java \
    scale deployment/carbon-aware-java \
    --replicas=0

echo
echo "4. Stop vmagent"

kubectl --context orbstack \
    -n kepler \
    scale deployment/vmagent \
    --replicas=0

echo
echo "5. Remove Kepler release"

if helm --kube-context orbstack \
    -n kepler status kepler >/dev/null 2>&1; then

    helm --kube-context orbstack \
        -n kepler uninstall kepler

else

    echo "[SKIP] Kepler is not installed"

fi

echo
echo "6. Stop VictoriaStack containers"

cd "$STACK_DIR"

docker --context orbstack compose \
    -f otel-single-node-local.yml stop

echo
echo "========================================"
echo " DEMO INFRASTRUCTURE STOPPED"
echo "========================================"

echo
echo "Preserved:"
echo "- VictoriaStack storage volumes"
echo "- Historical telemetry, subject to retention"
echo "- Experiment results"
echo "- Demo logs and generated prompts"
echo "- Java container image"
echo "- MCP configuration and skills"
