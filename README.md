
# Java Carbon-Aware AI Agent

An experimental, open-source reference architecture for exploring the relationship between Java application performance, resource consumption, energy consumption and carbon emissions using observability and AI agents.

The project investigates how application-level instrumentation, Kubernetes workload telemetry and hardware-derived power estimates can provide the foundations for carbon-aware AI-assisted application analysis.

## Project status

| Phase | Description | Status |
|---|---|---|
| 1 | Observability and energy telemetry infrastructure | Implemented and validated |
| 2 | Java application, OpenTelemetry and RETIT instrumentation | Implemented and validated |
| 3 | Carbon intensity integration | Implemented and validated |
| 4 | Controlled performance, energy and carbon experiments | Planned |
| 5 | MCP server and AI agent integration | Planned |

## Architecture

```text
Apple Silicon Mac
|
+-- macOS powermetrics
|       |
|   Python power collector --------------------+
|                                              |
+-- OrbStack Kubernetes                        |
|       |                                      |
|       +-- Java application                   |
|       |     +-- Baseline implementation      |
|       |     +-- Optimized implementation     |
|       |     +-- OpenTelemetry Java agent     |
|       |     +-- RETIT extension              |
|       |              |                       |
|       |             OTLP                     |
|       |              |                       |
|       +-- Kepler     |                       |
|             |        |                       |
|          vmagent     |                       |
|             |        |                       |
+-------------|--------|-----------------------|---+
              |        |                       |   |
        Remote write   |                       |   |
              |   OpenTelemetry Collector      |   |
              |        |                       |   |
              +--------+-----------------------+   |
                       |                           |
                     VMAuth                        |
                       |                           |
           +-----------+-----------+               |
           |           |           |               |
     VictoriaMetrics   |    VictoriaTraces         |
                  VictoriaLogs                     |
                                                   |
                  VictoriaStack / Docker Compose   |
---------------------------------------------------+

Future integration:

Carbon intensity data --> VictoriaMetrics

VictoriaStack --> MCP Server --> AI Agent
```

## Prerequisites

- Apple Silicon Mac (validated on Apple M4 with 24 GB RAM)
- OrbStack with Kubernetes enabled
- Docker and Docker Compose
- kubectl
- Helm
- Python 3
- Java 17
- Apache Maven
- curl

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
| Java | OpenJDK 17.0.19 (tested) |
| Apache Maven | 3.9.16 (tested) |
| Spring Boot | 3.5.8 |
| OpenTelemetry Java agent | 2.34.0 |
| OpenTelemetry Java API | 1.57.0 |
| RETIT Java agent extension | From release 0.1.5-beta |

## Repository structure

```text
java-carbon-aware-agent/
├── README.md
├── LICENSE
├── .gitignore
├── java-app/
│   ├── Dockerfile
│   ├── .dockerignore
│   ├── pom.xml
│   └── src/
│       ├── main/
│       └── test/
├── kubernetes/
│   ├── kepler-values.yaml
│   ├── vmagent.yaml
│   └── java-app.yaml
├── experiments/
│   ├── generate_dataset.py
│   └── data/
│       └── transactions.json
└── power-metrics/
    └── power_collector.py
```

Downloaded agents, compiled Java artifacts, generated datasets and experimental results are excluded from version control.

## Java application

The application is a Spring Boot REST service that processes JSON transaction datasets and generates aggregated revenue reports.

Two implementations expose the same functionality through different endpoints.

| Endpoint | Implementation |
|---|---|
| GET /health | Application health |
| POST /api/report/baseline | Repeated JSON parsing and separate aggregation passes |
| POST /api/report/optimized | Single JSON parsing and aggregation pass |

Both implementations return identical results:

- Total transaction count
- Total revenue in cents
- Revenue grouped by category

The implementations intentionally differ in their processing strategies to investigate how software design choices affect resource consumption.

Automated unit tests validate functional equivalence.

### Application instrumentation

The OpenTelemetry Java agent provides automatic instrumentation for HTTP requests and JVM runtime telemetry.

Additional application spans expose individual processing stages:

| Span | Purpose |
|---|---|
| report.process | Complete report processing |
| report.parse | JSON parsing |
| report.aggregate | Revenue aggregation |

The `report.mode` attribute distinguishes baseline and optimized processing.

The `report.parse.purpose` attribute identifies individual parsing operations.

The `report.transaction.count` attribute records the number of processed transactions.

The RETIT extension adds resource demand information, including CPU time and heap allocations associated with instrumented operations.

## Getting started

Run the following commands from the repository root unless otherwise specified.

### 1. Start VictoriaStack

The deployment is based on the upstream VictoriaStack single-node Docker Compose configuration, adapted for this experiment.

Upstream repository:

https://github.com/VictoriaMetrics/VictoriaStack

Reference upstream commit:

`7e42e8123126c589847498dbb4e7af944b6fabec`

The local configuration is currently excluded from this repository pending upstream licensing clarification.

The following configuration requirements describe the tested environment:

- Single-node VictoriaMetrics, VictoriaLogs and VictoriaTraces
- VMAuth as the ingestion gateway
- OpenTelemetry Collector with OTLP HTTP ingestion
- Exporter-level sending queues and batching
- Seven-day telemetry retention
- Persistent Docker volumes
- No Grafana or VMAlert deployment

Required host ports:

| Component | Port |
|---|---|
| OpenTelemetry Collector OTLP HTTP | 4318 |
| VMAuth | 8427 |
| VictoriaMetrics | 8428 |
| VictoriaLogs | 9428 |
| VictoriaTraces | 10428 |

Once the local configuration has been prepared, start VictoriaStack:

```bash
cd ~/VictoriaStack/deployment

docker --context orbstack compose \
  -f otel-single-node-local.yml up -d
```

The filename above refers to the locally adapted configuration and is not supplied by this repository.

Kubernetes workloads communicate with the Docker Compose deployment through OrbStack's `host.internal` hostname.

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

From the repository root:

```bash
cd power-metrics

sudo "$(command -v python3)" -u power_collector.py
```

The collector uses the native macOS `powermetrics` utility to obtain hardware-derived power estimates at approximately one-second intervals.

Power values are converted from milliwatts to watts. CPU energy is calculated using the actual elapsed sampling interval.

Keep this process running when collecting host-level energy telemetry.

### 5. Build and test the Java application

From the repository root:

```bash
cd java-app

mvn clean package
```

Run the unit tests separately:

```bash
mvn test
```

The application artifact is generated at:

```text
target/carbon-aware-java-0.1.0-SNAPSHOT.jar
```

### 6. Download the OpenTelemetry Java agent

From the `java-app` directory:

```bash
mkdir -p agents

curl -fL \
  https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v2.34.0/opentelemetry-javaagent.jar \
  -o agents/opentelemetry-javaagent.jar
```

### 7. Prepare the RETIT extension

Download the source archive for release `0.1.5-beta` from:

https://github.com/RETIT/opentelemetry-javaagent-extension/releases

Extract the archive into the `java-app/agents` directory.

Copy the bundled extension artifact:

```bash
cp agents/opentelemetry-javaagent-extension-0.1.5-beta/examples/quarkus-common/src/main/jib/otel/io.retit.opentelemetry.javaagent.extension.jar \
  agents/retit-extension.jar
```

The tested setup uses the RETIT extension with OpenTelemetry Java agent 2.34.0.

This combination has been validated experimentally on macOS and Linux ARM64. It does not imply official compatibility guarantees between these versions.

### 8. Run the instrumented Java application locally

This step is optional and can be used to validate instrumentation before containerization.

From the `java-app` directory:

```bash
OTEL_SERVICE_NAME=carbon-aware-java \
OTEL_RESOURCE_ATTRIBUTES="service.namespace=green-java,service.version=0.1.0,deployment.environment.name=local" \
OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4318 \
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
OTEL_METRICS_EXPORTER=otlp \
OTEL_TRACES_EXPORTER=otlp \
OTEL_LOGS_EXPORTER=otlp \
OTEL_METRIC_EXPORT_INTERVAL=10000 \
OTEL_TRACES_SAMPLER=always_on \
java \
  -javaagent:agents/opentelemetry-javaagent.jar \
  -Dotel.javaagent.extensions=agents/retit-extension.jar \
  -jar target/carbon-aware-java-0.1.0-SNAPSHOT.jar
```

Verify the application:

```bash
curl -fsS http://localhost:8080/health
```

Stop the local Java process before deploying the Kubernetes application.

### 9. Build the ARM64 Docker image

From the `java-app` directory:

```bash
docker --context orbstack build \
  --platform linux/arm64 \
  -t carbon-aware-java:0.1.0 .
```

Verify the image architecture:

```bash
docker --context orbstack image inspect \
  carbon-aware-java:0.1.0 \
  --format '{{.Os}}/{{.Architecture}}'
```

Expected output:

```text
linux/arm64
```

The Docker image contains the Java application, OpenTelemetry Java agent and RETIT extension.

### 10. Deploy the Java application to Kubernetes

From the repository root:

```bash
kubectl --context orbstack create namespace green-java \
  --dry-run=client -o yaml | \
  kubectl --context orbstack apply -f -

kubectl --context orbstack apply \
  -f kubernetes/java-app.yaml
```

Verify the deployment:

```bash
kubectl --context orbstack -n green-java \
  get pods
```

The initial deployment uses the following resource configuration:

| Resource | Configuration |
|---|---|
| Replicas | 1 |
| CPU request | 250m |
| CPU limit | 2 cores |
| Memory request | 512 MiB |
| Memory limit | 1 GiB |
| Initial JVM heap | 128 MiB |
| Maximum JVM heap | 512 MiB |

These values are initial experimental parameters, not production recommendations.

The Kubernetes deployment uses the locally built Docker image without requiring an external container registry.

### 11. Access the application

```bash
kubectl --context orbstack -n green-java \
  port-forward svc/carbon-aware-java 8080:8080
```

From another terminal:

```bash
curl -fsS http://localhost:8080/health
```

## Generating reproducible workloads

A small transaction dataset is included in the repository.

Larger deterministic datasets can be generated using the Python dataset generator.

From the repository root:

```bash
cd experiments

python3 generate_dataset.py --count 1000 --seed 42

python3 generate_dataset.py --count 10000 --seed 42

python3 generate_dataset.py --count 100000 --seed 42
```

Using a fixed random seed allows the same input datasets to be regenerated across experiments.

Generated datasets are excluded from version control.

### Validate functional equivalence

From the repository root:

```bash
DATA="experiments/data/transactions-10000-seed42.json"

for mode in baseline optimized; do
  curl -fsS -X POST \
    "http://localhost:8080/api/report/$mode" \
    -H 'Content-Type: application/json' \
    --data-binary @"$DATA"
  echo
done
```

Both implementations should produce identical reports.

### Generate validation traffic

```bash
DATA="experiments/data/transactions-10000-seed42.json"

for i in {1..100}; do
  for mode in baseline optimized; do
    curl -fsS -X POST \
      "http://localhost:8080/api/report/$mode" \
      -H 'Content-Type: application/json' \
      --data-binary @"$DATA" \
      -o /dev/null
  done
  sleep 0.5
done
```

This workload validates telemetry ingestion and correlation. It is not a controlled performance benchmark.

## Exploring telemetry

| Interface | URL |
|---|---|
| VictoriaMetrics | http://127.0.0.1:8428/vmui/ |
| VictoriaLogs | http://127.0.0.1:9428/select/vmui/ |
| VictoriaTraces | http://127.0.0.1:10428/select/vmui/ |

### Infrastructure telemetry

Kepler scrape availability:

```promql
up{job="kepler"}
```

Host CPU power:

```promql
macos_cpu_power_watts
```

Host combined CPU, GPU and ANE power:

```promql
macos_combined_power_watts
```

Cumulative host CPU energy:

```promql
macos_cpu_energy_joules_total
```

Kubernetes container CPU consumption:

```promql
rate(kepler_container_cpu_seconds_total[1m])
```

Synthetic Kubernetes pod CPU power:

```promql
kepler_pod_cpu_watts{energy_source="fake"}
```

### Java runtime telemetry

JVM CPU time:

```promql
{__name__="jvm.cpu.time",
 deployment\.environment\.name="kubernetes"}
```

Recent JVM CPU utilization:

```promql
{__name__="jvm.cpu.recent_utilization",
 deployment\.environment\.name="kubernetes"} * 100
```

JVM memory usage in MiB:

```promql
{__name__="jvm.memory.used",
 deployment\.environment\.name="kubernetes"} / 1024 / 1024
```

HTTP request count by route:

```promql
sum(
  {__name__="http.server.request.duration_count",
   deployment\.environment\.name="kubernetes"}
) by (http\.route)
```

### RETIT resource demand telemetry

CPU demand by HTTP route:

```promql
sum(
  {__name__="io.retit.resource.demand.cpu.ms",
   deployment\.environment\.name="kubernetes"}
) by (http\.route)
```

Memory resource demand by HTTP route, expressed in MiB:

```promql
sum(
  {__name__="io.retit.resource.demand.memory.bytes",
   deployment\.environment\.name="kubernetes"}
) by (http\.route) / 1024 / 1024
```

Additional RETIT process CPU metric:

```promql
{__name__="io.retit.emissions.java.process.cpu.time",
 deployment\.environment\.name="kubernetes"}
```

These queries are intended for telemetry discovery and validation.

Metric aggregation semantics must be established before interpreting the results as per-request measurements or comparing experimental workloads.

### Distributed tracing

VictoriaTraces provides visibility into HTTP requests, application processing stages and RETIT resource demand attributes.

Select the `carbon-aware-java` service in Trace Explorer.

Kubernetes deployment resource attribute:

```text
"resource_attr:deployment.environment.name":"kubernetes"
```

Java application resource attributes:

```text
"resource_attr:service.name":"carbon-aware-java"
AND "resource_attr:deployment.environment.name":"kubernetes"
```

Application spans include:

- POST /api/report/baseline
- POST /api/report/optimized
- report.process
- report.parse
- report.aggregate

RETIT also exposes span attributes such as:

- io.retit.startcputime
- io.retit.endcputime
- io.retit.startheapbyteallocation
- io.retit.endheapbyteallocation
- io.retit.startthread
- io.retit.endthread

These attributes provide additional visibility into CPU time and heap allocations associated with instrumented operations.

Garbage collection spans have also been observed in the tested environment.


## Carbon intensity integration

The project uses reproducible synthetic carbon intensity
scenarios to investigate how electricity carbon intensity
affects estimated operational emissions.

| Scenario | Carbon intensity (gCO2e/kWh) |
|---|---:|
| Low carbon | 50 |
| Medium carbon | 250 |
| High carbon | 500 |
| Very high carbon | 800 |

These values are synthetic and do not represent actual
regional electricity grid measurements.

### Start the carbon intensity publisher

From the repository root:

```bash
cd carbon-intensity

python3 -u carbon_publisher.py
```

The publisher reads `data/carbon_scenarios.csv` and sends
carbon intensity metrics to VictoriaMetrics through VMAuth
every 15 seconds.

No external API or additional Python dependencies are required.

### Operational carbon estimation

Operational carbon emissions are estimated using:

O = (E / 3,600,000) × I

Where:

- O is estimated operational emissions in gCO2e.
- E is CPU energy consumption in joules.
- I is carbon intensity in gCO2e/kWh.

Example MetricsQL query for estimated host CPU operational
emissions over a rolling five-minute window:

```promql
carbon_intensity_gco2e_per_kwh{source="synthetic"}
*
scalar(
  increase(
    macos_cpu_energy_joules_total{
      source="powermetrics",
      scope="host",
      host="apple-m4"
    }[5m]
  ) / 3600000
)
```

The same energy consumption results in 16 times more
estimated operational emissions under the very-high-carbon
scenario than under the low-carbon scenario.

Additional reusable queries are available in
[carbon-intensity/queries.md](carbon-intensity/queries.md).

### Measurement limitations

The current calculations estimate host CPU operational
emissions under synthetic electricity scenarios.

They do not represent the Java application's individual
carbon footprint or a complete Software Carbon Intensity
(SCI) score.

Kepler's synthetic energy metrics are excluded from
carbon calculations.

## Measurement model

The architecture combines three complementary measurement layers.

| Source | Measurement | Scope |
|---|---|---|
| OpenTelemetry | HTTP latency, request counts and JVM runtime telemetry | Application and JVM |
| RETIT | CPU time and heap allocation information | Instrumented Java operations |
| Kepler | CPU consumption and synthetic energy telemetry | Kubernetes workloads |
| macOS powermetrics | Hardware-derived CPU power and energy estimates | Physical host |

These sources provide different perspectives on resource consumption.

They are complementary measurements and must not be added together as independent energy contributions.

## Measurement boundaries and limitations

- macOS power metrics represent host-level hardware-derived estimates, not individual Java application measurements.
- Combined power covers CPU, GPU and ANE, not the entire laptop.
- Kepler provides Kubernetes workload CPU telemetry and synthetic energy metrics in this environment.
- Synthetic energy metrics must not be used to calculate actual carbon emissions.
- Host-level energy consumption must not be directly attributed to an individual Kubernetes workload.
- The Python collector's cumulative energy counter resets when the process restarts.
- Heap allocations are not equivalent to retained memory or total process memory.
- Nested spans may contain overlapping resource consumption measurements.
- Baseline and optimized implementations produce different numbers of custom spans, which may introduce different instrumentation overhead.
- JVM warm-up, garbage collection, resource limits and background host activity may affect experimental results.
- RETIT energy estimation models and their coefficients have not yet been validated for this environment.
- Carbon intensity and application-level energy estimation are not yet implemented.
- Current validation workloads do not constitute reproducible performance benchmarks.

## Stopping the environment

Stop the Python power collector and Kubernetes port-forward processes with `Ctrl+C`.

To stop the Java application without deleting its deployment configuration:

```bash
kubectl --context orbstack -n green-java \
  scale deployment carbon-aware-java --replicas=0
```

To restart it:

```bash
kubectl --context orbstack -n green-java \
  scale deployment carbon-aware-java --replicas=1
```

Stop VictoriaStack from its local deployment directory:

```bash
cd ~/VictoriaStack/deployment

docker --context orbstack compose \
  -f otel-single-node-local.yml stop
```

This preserves the Docker volumes and stored telemetry.

### Optional cleanup

From the repository root, remove the Java application:

```bash
kubectl --context orbstack delete \
  -f kubernetes/java-app.yaml
```

Remove the Kubernetes monitoring components:

```bash
kubectl --context orbstack delete \
  -f kubernetes/vmagent.yaml

helm uninstall kepler \
  --namespace kepler \
  --kube-context orbstack
```

## Roadmap

### Phase 1 — Observability and energy telemetry

- [x] Local VictoriaStack deployment
- [x] OpenTelemetry ingestion pipeline
- [x] Kubernetes connectivity
- [x] Kepler integration
- [x] vmagent integration
- [x] Native macOS power telemetry
- [x] Initial workload correlation experiment

### Phase 2 — Java application and instrumentation

- [x] Spring Boot Java application
- [x] Baseline and optimized implementations
- [x] Automated functional equivalence tests
- [x] Deterministic transaction dataset generator
- [x] OpenTelemetry Java agent instrumentation
- [x] Custom application spans
- [x] RETIT OpenTelemetry Java agent extension
- [x] ARM64 Docker image
- [x] Kubernetes application deployment
- [x] End-to-end telemetry validation

### Phase 3 — Carbon intensity integration

- [x] Reproducible carbon intensity dataset
- [x] Carbon intensity ingestion
- [x] Operational carbon estimation
- [x] Explicit measurement boundaries and data provenance

### Phase 4 — Controlled experiments

- [ ] Automated workload runner
- [ ] JVM warm-up and measurement methodology
- [ ] Baseline versus optimized implementation experiments
- [ ] Kubernetes resource configuration experiments
- [ ] Instrumentation overhead experiments
- [ ] Energy estimation methodology
- [ ] Carbon intensity scenario experiments
- [ ] Reproducible experimental results

### Phase 5 — AI agent integration

- [ ] MCP server integration
- [ ] Carbon-aware AI agent skill
- [ ] Evidence-based resource efficiency analysis
- [ ] Measurement uncertainty and limitations
- [ ] AI agent response validation

## Related open-source projects

- [VictoriaStack](https://github.com/VictoriaMetrics/VictoriaStack)
- [VictoriaMetrics](https://github.com/VictoriaMetrics/VictoriaMetrics)
- [VictoriaLogs](https://github.com/VictoriaMetrics/VictoriaLogs)
- [VictoriaTraces](https://github.com/VictoriaMetrics/VictoriaTraces)
- [OpenTelemetry](https://opentelemetry.io/)
- [OpenTelemetry Java Instrumentation](https://github.com/open-telemetry/opentelemetry-java-instrumentation)
- [Kepler](https://github.com/sustainable-computing-io/kepler)
- [RETIT OpenTelemetry Java Agent Extension](https://github.com/RETIT/opentelemetry-javaagent-extension)
- [Green Software Foundation](https://greensoftware.foundation/)

The local VictoriaStack deployment is adapted from the upstream project. Its configuration files are currently excluded from this repository pending licensing clarification.

## License

This project's original source code is licensed under the Apache License 2.0.

Third-party components remain subject to their respective licenses.

