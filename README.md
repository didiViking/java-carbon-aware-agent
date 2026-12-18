# Java Carbon-Aware AI Agent

An experimental, open-source reference architecture for exploring the relationship between Java application performance, resource consumption, energy consumption and carbon emissions using observability and AI agents.

## Project status

Phase 1 — Observability and energy telemetry infrastructure — implemented and validated.

Java application instrumentation, carbon intensity integration and AI agent capabilities will be introduced in subsequent phases.

## Architecture

```text
macOS powermetrics
        |
Python power collector -----------+
                                  |
Kubernetes                        |
  Kepler --> vmagent -------------+
                                  |
                               VMAuth
                                  |
                            VictoriaMetrics

Future integration:

Java application + OpenTelemetry + RETIT
        |
OpenTelemetry Collector
        |
      VMAuth
        |
VictoriaMetrics / VictoriaLogs / VictoriaTraces
        |
      MCP Server
        |
      AI Agent
```

## Prerequisites

- Apple Silicon Mac (validated on Apple M4 with 24 GB RAM)
- OrbStack with Kubernetes enabled
- Docker and Docker Compose
- kubectl
- Helm
- Python 3

The environment is designed to run locally without external hardware, cloud services or Grafana.

## Components

| Component | Version |
|---|---|
| VictoriaMetrics | v1.158.0 |
| VictoriaLogs | v1.56.0 |
| VictoriaTraces | v0.13.0 |
| VMAuth | v1.158.0 |
| vmagent | v1.158.0 |
| OpenTelemetry Collector Contrib | 0.167.0 |
| Kepler | 0.14.3 |
| Python | 3.13.5 (tested) |

## Getting started

### 1. Start VictoriaStack

```bash
cd victoriastack

docker --context orbstack compose \
  -f otel-single-node-local.yml up -d

cd ..
```

The deployment is based on the upstream VictoriaStack single-node Docker Compose configuration, adapted for this experiment.

The local VictoriaStack configuration is currently excluded from this repository pending upstream licensing clarification.

Refer to https://github.com/VictoriaMetrics/VictoriaStack for the original deployment configuration.

### 2. Deploy Kepler

```bash
helm upgrade --install kepler \
  oci://quay.io/sustainable_computing_io/charts/kepler \
  --version 0.14.3 \
  --namespace kepler \
  --create-namespace \
  --kube-context orbstack \
  -f kubernetes/kepler-values.yaml
```

Kepler is configured to use its fake CPU power meter because hardware power sensors are not available in the tested virtualized Kubernetes environment.

### 3. Deploy vmagent

```bash
kubectl --context orbstack apply \
  -f kubernetes/vmagent.yaml
```

vmagent scrapes Kepler every 15 seconds and forwards metrics to VictoriaMetrics through VMAuth.

Synthetic energy metrics are explicitly labeled with `energy_source="fake"`.

### 4. Start the macOS power collector

```bash
cd power-metrics

sudo "$(command -v python3)" -u power_collector.py
```

The collector uses the native macOS `powermetrics` utility to obtain hardware-derived power estimates at approximately one-second intervals.

Power values are converted from milliwatts to watts. CPU energy is calculated using the actual elapsed sampling interval.

## Exploring telemetry

| Interface | URL |
|---|---|
| VictoriaMetrics | http://127.0.0.1:8428/vmui/ |
| VictoriaLogs | http://127.0.0.1:9428/select/vmui/ |
| VictoriaTraces | http://127.0.0.1:10428/select/vmui/ |

Example MetricsQL queries:

```promql
up{job="kepler"}
```

```promql
macos_cpu_power_watts
```

```promql
macos_combined_power_watts
```

```promql
macos_cpu_energy_joules_total
```

```promql
rate(kepler_container_cpu_seconds_total[1m])
```

```promql
kepler_pod_cpu_watts{energy_source="fake"}
```

## Measurement boundaries and limitations

- macOS power metrics represent host-level hardware-derived estimates, not individual Java application measurements.
- Combined power covers CPU, GPU and ANE, not the entire laptop.
- Kepler provides Kubernetes workload CPU telemetry and synthetic energy metrics in this environment.
- Synthetic energy metrics must not be used to calculate actual carbon emissions.
- Host-level energy consumption must not be directly attributed to an individual Kubernetes workload.
- The Python collector's cumulative energy counter resets when the process restarts.
- Carbon intensity and application-level energy estimation are not yet implemented.

## Stopping the environment

Stop the Python collector with `Ctrl+C`.

Stop VictoriaStack from the repository root:

```bash
docker --context orbstack compose \
  -f victoriastack/otel-single-node-local.yml stop
```

This preserves the Docker volumes and stored telemetry.

To remove the Kubernetes monitoring components:

```bash
kubectl --context orbstack delete \
  -f kubernetes/vmagent.yaml

helm uninstall kepler \
  --namespace kepler \
  --kube-context orbstack
```

## Roadmap

- [x] Local VictoriaStack deployment
- [x] OpenTelemetry ingestion pipeline
- [x] Kubernetes connectivity
- [x] Kepler integration
- [x] vmagent integration
- [x] Native macOS power telemetry
- [x] Initial workload correlation experiment
- [ ] Java application instrumentation
- [ ] RETIT OpenTelemetry Java agent extension
- [ ] Carbon intensity integration
- [ ] MCP server integration
- [ ] Carbon-aware AI agent skill
- [ ] Controlled performance and energy experiments
- [ ] Reproducible benchmarking methodology

## Related open-source projects

- [VictoriaStack](https://github.com/VictoriaMetrics/VictoriaStack)
- [VictoriaMetrics](https://github.com/VictoriaMetrics/VictoriaMetrics)
- [VictoriaLogs](https://github.com/VictoriaMetrics/VictoriaLogs)
- [VictoriaTraces](https://github.com/VictoriaMetrics/VictoriaTraces)
- [OpenTelemetry](https://opentelemetry.io/)
- [Kepler](https://github.com/sustainable-computing-io/kepler)
- [RETIT OpenTelemetry Java Agent Extension](https://github.com/RETIT/opentelemetry-javaagent-extension)
- [Green Software Foundation](https://greensoftware.foundation/)

The VictoriaStack configuration in this repository is adapted from the upstream project.
