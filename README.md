
# Java Carbon-Aware AI Agent

Can an AI agent understand the environmental implications of running a Java application using observability data?

This experimental, open-source reference architecture explores the relationship between Java application performance, resource consumption, energy consumption and carbon emissions.

The project combines OpenTelemetry, RETIT, Kepler, native macOS power telemetry and VictoriaStack to establish the foundations for carbon-aware AI-assisted application analysis.

The ultimate objective is to enable an AI agent to investigate application resource efficiency, interpret sustainability telemetry and provide evidence-based recommendations while understanding measurement boundaries and uncertainty.

## Project status

| Phase | Description | Status |
|---|---|---|
| 1 | Observability and energy telemetry infrastructure | Completed |
| 2 | Java application, OpenTelemetry and RETIT instrumentation | Completed |
| 3 | Carbon intensity integration | Completed |
| 4 | Resource efficiency and carbon experiments | Completed |
| 5 | MCP server integration | Next |
| 6 | Carbon-aware AI skills | Planned |
| 7 | AI agent validation and demonstration | Planned |

## Architecture

```mermaid
flowchart TD
    subgraph MAC["Apple Silicon Mac"]
        PM["macOS powermetrics"]
        PC["Python power collector"]
        CI["Carbon intensity publisher"]

        subgraph K8S["OrbStack Kubernetes"]
            JAVA["Java application"]
            BASE["Baseline implementation"]
            OPT["Optimized implementation"]
            OTEL["OpenTelemetry Java agent + RETIT"]
            KEP["Kepler"]
            VMA["vmagent"]

            JAVA --> BASE
            JAVA --> OPT
            JAVA --> OTEL
            KEP --> VMA
        end

        subgraph STACK["VictoriaStack - Docker Compose"]
            COL["OpenTelemetry Collector"]
            AUTH["VMAuth"]
            VM["VictoriaMetrics"]
            VL["VictoriaLogs"]
            VT["VictoriaTraces"]

            COL --> AUTH
            AUTH --> VM
            AUTH --> VL
            AUTH --> VT
        end

        PM --> PC
        PC --> AUTH
        CI --> AUTH
        OTEL -->|OTLP| COL
        VMA -->|Remote write| AUTH
    end

    VM -.-> MCP["MCP Server - planned"]
    MCP -.-> AI["AI Agent - planned"]
    SKILL["Carbon-aware skills - planned"] -.-> AI
```

The environment runs locally without external hardware,
cloud observability services or Grafana.

## Preliminary findings

Six controlled workload experiments were conducted to
generate comparative telemetry for the AI agent.

Both Java implementations processed identical input datasets
and produced equivalent reports.

Each experiment consisted of:

- 10,000 input transactions per request
- 1,000 successful HTTP requests
- 10 million input transactions processed
- 30-second JVM warm-up
- Sequential request execution
- Three repetitions per implementation

All six experiments completed without failed requests.

### Resource efficiency

Median values across three experiments per implementation:

| Metric | Baseline | Optimized | Change |
|---|---:|---:|---:|
| Execution time (s) | 12.710 | 10.817 | -14.9% |
| Requests/sec | 78.676 | 92.450 | +17.5% |
| Mean latency (ms) | 12.644 | 10.748 | -15.0% |
| RETIT CPU/request (ms) | 3.093 | 1.428 | -53.8% |
| Heap allocation/request (MiB) | 11.373 | 4.921 | -56.7% |
| JVM process CPU time (s) | 4.310 | 2.350 | -45.5% |
| Observed host CPU energy (J) | 118.870 | 80.822 | -32.0% |

The optimized implementation demonstrated lower application
resource demand, which coincided with lower observed host
CPU energy consumption.

These results are preliminary observations from a single
laptop, not generalizable Java performance benchmarks.

### Estimated carbon emissions

Using the median observed host CPU energy measurements:

| Carbon intensity (gCO2e/kWh) | Baseline (mgCO2e) | Optimized (mgCO2e) |
|---:|---:|---:|
| 50 | 1.651 | 1.123 |
| 250 | 8.255 | 5.613 |
| 500 | 16.510 | 11.225 |
| 800 | 26.416 | 17.960 |

At identical carbon intensity, estimated host CPU operational
emissions decreased by approximately 32%.

These estimates do not represent the Java application's
individual carbon footprint.

Further details:

- [Experimental findings](experiments/findings/01-baseline-vs-optimized.md)
- [Individual experiment results](experiments/results/baseline-vs-optimized/)
- [Carbon intensity queries](carbon-intensity/queries.md)

## Measurement model

The architecture combines complementary sources of telemetry.

| Source | Measurement | Scope |
|---|---|---|
| OpenTelemetry | HTTP latency, request counts and JVM runtime telemetry | Application and JVM |
| RETIT | CPU time and heap allocations | Instrumented Java operations |
| Kepler | CPU consumption and simulated energy telemetry | Kubernetes workloads |
| macOS powermetrics | Hardware-derived power and energy estimates | Physical host |
| Carbon intensity publisher | Synthetic electricity carbon intensity | Carbon scenarios |

These sources provide different perspectives on resource
consumption and must not be added together as independent
energy contributions.

## Prerequisites

- Apple Silicon Mac
- OrbStack with Kubernetes enabled
- Docker and Docker Compose
- kubectl
- Helm
- Python 3
- Java 17
- Apache Maven
- curl

The environment was validated on an Apple M4 with 24 GB RAM.

## Component versions

| Component | Version |
|---|---|
| VictoriaMetrics | v1.158.0 |
| VictoriaLogs | v1.56.0 |
| VictoriaTraces | v0.13.0 |
| VMAuth | v1.158.0 |
| vmagent | v1.158.0 |
| OpenTelemetry Collector Contrib | 0.167.0 |
| Kepler | 0.14.3 |
| Python | 3.13.5 |
| OpenJDK | 17.0.19 |
| Apache Maven | 3.9.16 |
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
├── power-metrics/
│   └── power_collector.py
├── carbon-intensity/
│   ├── carbon_publisher.py
│   ├── queries.md
│   └── data/
│       └── carbon_scenarios.csv
└── experiments/
    ├── generate_dataset.py
    ├── run_workload.py
    ├── collect_telemetry.py
    ├── data/
    │   └── transactions.json
    ├── findings/
    │   └── 01-baseline-vs-optimized.md
    └── results/
        └── baseline-vs-optimized/
            └── Six enriched JSON results
```

Downloaded agents, compiled Java artifacts, generated
datasets and temporary experimental results are excluded
from version control.

Selected validated experiment results and reference datasets
are explicitly included for reproducibility.

## Java application

The application is a Spring Boot REST service that processes
JSON transaction datasets and generates aggregated revenue
reports.

| Endpoint | Description |
|---|---|
| GET /health | Application health |
| POST /api/report/baseline | Repeated JSON parsing and separate aggregation passes |
| POST /api/report/optimized | Single JSON parsing and aggregation pass |

Both implementations return:

- Total transaction count
- Total revenue in cents
- Revenue grouped by category

Automated unit tests validate functional equivalence.

### Application instrumentation

The OpenTelemetry Java agent provides automatic HTTP
instrumentation and JVM runtime telemetry.

Custom application spans expose individual processing stages.

| Span | Purpose |
|---|---|
| report.process | Complete report processing |
| report.parse | JSON parsing |
| report.aggregate | Revenue aggregation |

Additional span attributes:

- `report.mode`
- `report.parse.purpose`
- `report.transaction.count`

The RETIT extension adds resource demand information,
including CPU time and heap allocations associated with
instrumented Java operations.

## Getting started

Clone the repository:

```bash
git clone https://github.com/didiViking/java-carbon-aware-agent.git

cd java-carbon-aware-agent
```

Unless otherwise specified, run the following commands
from the repository root.

### 1. Start VictoriaStack

The deployment is based on the upstream VictoriaStack
single-node Docker Compose configuration.

Upstream repository:

https://github.com/VictoriaMetrics/VictoriaStack

Reference upstream commit:

`7e42e8123126c589847498dbb4e7af944b6fabec`

The locally adapted configuration files are currently
excluded from this repository pending upstream licensing
clarification.

The tested configuration includes:

- Single-node VictoriaMetrics, VictoriaLogs and VictoriaTraces
- VMAuth as the ingestion gateway
- OpenTelemetry Collector with OTLP HTTP ingestion
- Exporter-level sending queues and batching
- Seven-day telemetry retention
- Persistent Docker volumes
- No Grafana or VMAlert deployment

Required host ports:

| Component | Port |
|---|---:|
| OpenTelemetry Collector OTLP HTTP | 4318 |
| VMAuth | 8427 |
| VictoriaMetrics | 8428 |
| VictoriaLogs | 9428 |
| VictoriaTraces | 10428 |

Required ingestion routes:

| Signal | Ingestion route |
|---|---|
| Application telemetry | OTLP HTTP on port 4318 |
| Prometheus remote write | VMAuth `/metrics/insert/api/v1/write` |
| Prometheus text import | VMAuth `/metrics/insert/api/v1/import/prometheus` |

Once the local configuration has been prepared:

```bash
cd ~/VictoriaStack/deployment

docker --context orbstack compose \
  -f otel-single-node-local.yml up -d
```

The filename above refers to the locally adapted
configuration and is not supplied by this repository.

The OpenTelemetry Collector forwards metrics, logs and
traces through VMAuth to their respective storage backends.

Kubernetes workloads communicate with the Docker Compose
deployment through OrbStack's `host.internal` hostname.

### 2. Deploy Kepler

From the repository root:

```bash
helm upgrade --install kepler \
  oci://quay.io/sustainable-computing_io/charts/kepler \
  --version 0.14.3 \
  --namespace kepler \
  --create-namespace \
  --kube-context orbstack \
  -f kubernetes/kepler-values.yaml
```

Kepler uses its fake CPU power meter because a real hardware
power meter was not available in the tested virtualized
Kubernetes environment.

Kepler's simulated energy metrics are used to demonstrate
telemetry integration, not to estimate actual emissions.

### 3. Deploy vmagent

```bash
kubectl --context orbstack apply \
  -f kubernetes/vmagent.yaml
```

vmagent scrapes Kepler every 15 seconds and forwards
metrics to VictoriaMetrics through VMAuth.

Simulated energy metrics are explicitly labeled:

```text
energy_source="fake"
```

### 4. Start the macOS power collector

In a dedicated terminal:

```bash
cd ~/java-carbon-aware-agent/power-metrics

sudo "$(command -v python3)" -u power_collector.py
```

The collector uses the native macOS `powermetrics` utility
to obtain hardware-derived power estimates at approximately
one-second intervals.

Power values are converted from milliwatts to watts.

Cumulative CPU energy is calculated using the actual elapsed
sampling interval:

```text
Energy (J) = Power (W) × Sampling interval (s)
```

Keep this process running during experiments.

### 5. Start the carbon intensity publisher

In another dedicated terminal:

```bash
cd ~/java-carbon-aware-agent/carbon-intensity

python3 -u carbon_publisher.py
```

The publisher reads `data/carbon_scenarios.csv` and sends
carbon intensity metrics to VictoriaMetrics through VMAuth
every 15 seconds.

No external API or additional Python dependencies are
required.

### 6. Build and test the Java application

```bash
cd ~/java-carbon-aware-agent/java-app

mvn clean package
```

Run the unit tests separately if required:

```bash
mvn test
```

The application artifact is generated at:

```text
target/carbon-aware-java-0.1.0-SNAPSHOT.jar
```

### 7. Download the OpenTelemetry Java agent

From the `java-app` directory:

```bash
mkdir -p agents

curl -fL \
  https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v2.34.0/opentelemetry-javaagent.jar \
  -o agents/opentelemetry-javaagent.jar
```

### 8. Prepare the RETIT extension

Download the source archive for release `0.1.5-beta` from:

https://github.com/RETIT/opentelemetry-javaagent-extension/releases

Extract the archive into the `java-app/agents` directory.

Copy the bundled extension artifact:

```bash
cp agents/opentelemetry-javaagent-extension-0.1.5-beta/examples/quarkus-common/src/main/jib/otel/io.retit.opentelemetry.javaagent.extension.jar \
  agents/retit-extension.jar
```

The extension has been tested with OpenTelemetry Java agent
2.34.0 on macOS and Linux ARM64.

This does not imply official compatibility guarantees
between these versions.

### 9. Run the application locally (optional)

This step validates instrumentation before containerization.

From the `java-app` directory:

```bash
OTEL_SERVICE_NAME=carbon-aware-java \
OTEL_RESOURCE_ATTRIBUTES="service.namespace=green-java,service.version=0.1.0,deployment.environment.name=local" \
OTEL_EXPORTER_OTLP_ENDPOINT=http://127.0.0.1:4318 \
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
OTEL_METRICS_EXPORTER=otlp \
OTEL_TRACES_EXPORTER=otlp \
OTEL_LOGS_EXPORTER=otlp \
OTEL_METRIC_EXPORT_INTERVAL=1000 \
OTEL_TRACES_SAMPLER=always_on \
java \
  -javaagent:agents/opentelemetry-javaagent.jar \
  -Dotel.javaagent.extensions=agents/retit-extension.jar \
  -jar target/carbon-aware-java-0.1.0-SNAPSHOT.jar
```

Verify the application from another terminal:

```bash
curl -fsS http://localhost:8080/health
```

Stop the local Java process before deploying the Kubernetes
application.

### 10. Build the ARM64 Docker image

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

The image contains the Java application, OpenTelemetry Java
agent and RETIT extension.

### 11. Deploy the Java application

```bash
cd ~/java-carbon-aware-agent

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

Experimental resource configuration:

| Resource | Configuration |
|---|---|
| Replicas | 1 |
| CPU request | 250m |
| CPU limit | 2 cores |
| Memory request | 512 MiB |
| Memory limit | 1 GiB |
| Initial JVM heap | 128 MiB |
| Maximum JVM heap | 512 MiB |
| Metric export interval | 1 second |
| Trace sampling | Always on |

These values are experimental parameters, not production
recommendations.

Ensure that the metric export interval matches the
experimental configuration:

```bash
kubectl --context orbstack -n green-java \
  set env deployment/carbon-aware-java \
  OTEL_METRIC_EXPORT_INTERVAL=1000

kubectl --context orbstack -n green-java \
  rollout status deployment/carbon-aware-java
```

The deployment uses the locally built Docker image without
requiring an external container registry.

### 12. Access the application

In a dedicated terminal:

```bash
kubectl --context orbstack -n green-java \
  port-forward svc/carbon-aware-java 8080:8080
```

From another terminal:

```bash
curl -fsS http://localhost:8080/health
```

## Reproducing the experiments

### Generate a deterministic dataset

```bash
cd ~/java-carbon-aware-agent/experiments

python3 generate_dataset.py --count 10000 --seed 42
```

Using a fixed random seed allows the same input dataset
to be regenerated.

### Validate functional equivalence

From the `experiments` directory:

```bash
DATA="data/transactions-10000-seed42.json"

for mode in baseline optimized; do
  curl -fsS -X POST \
    "http://localhost:8080/api/report/$mode" \
    -H 'Content-Type: application/json' \
    --data-binary @"$DATA"
  echo
done
```

Both implementations should produce identical reports.

### Run a baseline experiment

Ensure that VictoriaStack, the Java application, the
Kubernetes port-forward, the power collector and the
carbon intensity publisher are running.

```bash
python3 run_workload.py \
  --mode baseline \
  --count 10000 \
  --warmup 30 \
  --requests 1000
```

Collect the corresponding telemetry:

```bash
sleep 15

python3 collect_telemetry.py \
  "$(ls -t results/baseline-10000-*.json | \
  grep -v '\.enriched\.json$' | head -1)"
```

### Run an optimized experiment

```bash
python3 run_workload.py \
  --mode optimized \
  --count 10000 \
  --warmup 30 \
  --requests 1000
```

Collect the corresponding telemetry:

```bash
sleep 15

python3 collect_telemetry.py \
  "$(ls -t results/optimized-10000-*.json | \
  grep -v '\.enriched\.json$' | head -1)"
```

### Experiment output

The workload runner records:

- Experiment start and end timestamps
- Successful and failed requests
- Transactions processed
- Execution time and throughput
- Mean, P50, P95 and P99 latency

The telemetry collector enriches these results with:

- Validated HTTP request counts
- RETIT request CPU time
- RETIT heap allocations
- JVM process CPU time
- Observed host CPU power and energy
- Estimated emissions under synthetic carbon scenarios

The telemetry collector queries historical metric snapshots
using the experiment timestamps.

Request counter validation helps detect mismatches between
the workload runner and exported telemetry.

Run experiments sequentially and avoid overlapping
application traffic.

The published findings use three runs per implementation,
executed in the following order:

```text
baseline, optimized, optimized, baseline, baseline, optimized
```

The first pair was executed manually, followed by four
sequential automated runs.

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

Kubernetes container CPU consumption:

```promql
rate(kepler_container_cpu_seconds_total[1m])
```

Simulated Kubernetes pod CPU power:

```promql
kepler_pod_cpu_watts{energy_source="fake"}
```

Host CPU power:

```promql
macos_cpu_power_watts
```

Combined CPU, GPU and ANE power:

```promql
macos_combined_power_watts
```

Cumulative host CPU energy:

```promql
macos_cpu_energy_joules_total
```

### Java runtime telemetry

JVM CPU time:

```promql
{__name__="jvm.cpu.time",
 deployment\.environment\.name="kubernetes",
 service\.name="carbon-aware-java"}
```

Recent JVM CPU utilization:

```promql
{__name__="jvm.cpu.recent_utilization",
 deployment\.environment\.name="kubernetes",
 service\.name="carbon-aware-java"} * 100
```

JVM memory usage in MiB:

```promql
{__name__="jvm.memory.used",
 deployment\.environment\.name="kubernetes",
 service\.name="carbon-aware-java"} / 1024 / 1024
```

HTTP request rate by route:

```promql
sum(
  rate(
    {__name__="http.server.request.duration_count",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java",
     http\.route=~"/api/report/.*"}[5m]
  )
) by (http\.route)
```

### RETIT resource demand telemetry

Average request CPU demand in milliseconds by HTTP route:

```promql
sum(
  rate(
    {__name__="io.retit.resource.demand.cpu.ms",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java",
     http\.route=~"/api/report/.*"}[5m]
  )
) by (http\.route)
/
sum(
  rate(
    {__name__="http.server.request.duration_count",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java",
     http\.route=~"/api/report/.*"}[5m]
  )
) by (http\.route)
```

Average heap allocation per request in MiB:

```promql
sum(
  rate(
    {__name__="io.retit.resource.demand.memory.bytes",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java",
     http\.route=~"/api/report/.*"}[5m]
  )
) by (http\.route)
/
sum(
  rate(
    {__name__="http.server.request.duration_count",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java",
     http\.route=~"/api/report/.*"}[5m]
  )
) by (http\.route)
/ 1024 / 1024
```

JVM process CPU consumption in CPU cores:

```promql
sum(
  rate(
    {__name__="io.retit.emissions.java.process.cpu.time",
     deployment\.environment\.name="kubernetes",
     service\.name="carbon-aware-java"}[1m]
  )
) / 1000
```

These rolling-window queries are intended for exploratory
analysis.

The published experiment results use validated counter
snapshots associated with individual measurement windows.

### Distributed tracing

VictoriaTraces provides visibility into HTTP requests,
application processing stages and RETIT resource demand
attributes.

Select the `carbon-aware-java` service in Trace Explorer.

Filter Kubernetes application traces:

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

RETIT span attributes include:

- `io.retit.startcputime`
- `io.retit.endcputime`
- `io.retit.startheapbyteallocation`
- `io.retit.endheapbyteallocation`
- `io.retit.startthread`
- `io.retit.endthread`

These attributes provide additional visibility into CPU
time and heap allocations associated with instrumented
operations.

Nested span measurements may overlap and must not be
summed indiscriminately.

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

These values do not represent actual regional electricity
grid measurements.

### Operational carbon estimation

```text
O = (E / 3,600,000) × I
```

Where:

- O is estimated operational emissions in gCO2e.
- E is observed host CPU energy in joules.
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

## AI agent integration

The next phase will expose observability and sustainability
telemetry to an AI agent through the Model Context Protocol
(MCP).

Existing VictoriaMetrics skills will be evaluated and reused
where appropriate.

A carbon-aware skill will provide additional domain knowledge
for interpreting resource consumption, energy and carbon
intensity.

### Example questions for the AI agent

- Which Java implementation is more resource efficient?
- How much CPU time is consumed per request?
- Does the optimized implementation allocate less memory?
- Do lower application resource requirements coincide with
  lower host CPU energy consumption?
- How does carbon intensity affect estimated emissions?
- Can application-level carbon emissions be calculated from
  the available telemetry?
- Which measurements are observed, simulated or estimated?
- What additional telemetry would improve the analysis?

### Expected agent behavior

The agent should:

- Retrieve relevant telemetry through read-only access.
- Identify the source, scope and units of each metric.
- Compare equivalent workloads and measurement windows.
- Distinguish application-level and host-level measurements.
- Validate the amount of completed work before comparison.
- Distinguish observed, simulated and estimated values.
- Explain uncertainty and missing information.
- Avoid unsupported carbon footprint claims.
- Provide evidence-based resource efficiency recommendations.

MCP integration and carbon-aware skills are not yet
implemented.

## Measurement boundaries and limitations

- macOS power metrics represent host-level hardware-derived
  estimates, not individual Java application measurements.

- Combined power covers CPU, GPU and ANE, not the entire
  laptop.

- Host CPU energy includes background processes and the
  observability infrastructure.

- Kepler uses a simulated power meter in this environment.
  Its simulated energy metrics are excluded from carbon
  calculations.

- Carbon intensity scenarios are synthetic.

- Host-level energy cannot be directly attributed to an
  individual Kubernetes workload.

- The Python power collector's cumulative energy counter
  resets when the process restarts.

- RETIT request CPU measurements cover eligible instrumented
  request threads, not all JVM activity.

- RETIT request CPU time is recorded with millisecond
  granularity.

- Heap allocations are not equivalent to retained memory
  or total process memory.

- Nested spans may contain overlapping resource consumption
  measurements.

- Baseline and optimized implementations produce different
  numbers of custom spans. Instrumentation overhead has
  not been isolated.

- JVM warm-up, garbage collection, resource limits and
  background host activity may affect experimental results.

- Energy measurement boundaries are approximate because
  power telemetry is collected at discrete intervals.

- RETIT energy estimation models and their coefficients
  have not been validated for this environment.

- The experiments provide preliminary comparative evidence,
  not a comprehensive performance benchmark.

- Estimated host CPU operational emissions do not represent
  the application's complete carbon footprint or a full
  Software Carbon Intensity (SCI) score.

## Stopping the environment

Stop the following processes with `Ctrl+C`:

- Python power collector
- Carbon intensity publisher
- Kubernetes port-forward

Stop the Java application without deleting its deployment:

```bash
kubectl --context orbstack -n green-java \
  scale deployment carbon-aware-java --replicas=0
```

Restart the Java application:

```bash
kubectl --context orbstack -n green-java \
  scale deployment carbon-aware-java --replicas=1
```

Restart the port-forward after the application is ready.

Stop VictoriaStack:

```bash
cd ~/VictoriaStack/deployment

docker --context orbstack compose \
  -f otel-single-node-local.yml stop
```

This preserves the Docker volumes and stored telemetry.

### Optional cleanup

From the repository root:

```bash
kubectl --context orbstack delete \
  -f kubernetes/java-app.yaml

kubectl --context orbstack delete \
  -f kubernetes/vmagent.yaml

helm uninstall kepler \
  --namespace kepler \
  --kube-context orbstack
```

## Roadmap

### Phase 1 - Observability and energy telemetry

- [x] Local VictoriaStack deployment
- [x] OpenTelemetry ingestion pipeline
- [x] Kubernetes connectivity
- [x] Kepler integration
- [x] vmagent integration
- [x] Native macOS power telemetry

### Phase 2 - Java application and instrumentation

- [x] Spring Boot Java application
- [x] Baseline and optimized implementations
- [x] Automated functional equivalence tests
- [x] Deterministic dataset generator
- [x] OpenTelemetry Java agent instrumentation
- [x] Custom application spans
- [x] RETIT extension integration
- [x] ARM64 Docker image
- [x] Kubernetes application deployment
- [x] End-to-end telemetry validation

### Phase 3 - Carbon intensity integration

- [x] Reproducible carbon intensity scenarios
- [x] Carbon intensity ingestion
- [x] Host CPU operational carbon estimation
- [x] Measurement boundaries and data provenance

### Phase 4 - Resource efficiency experiments

- [x] Automated workload runner
- [x] JVM warm-up and measurement methodology
- [x] Automated telemetry collection
- [x] Request count validation
- [x] Six fixed-work experiments
- [x] Application resource efficiency comparison
- [x] Host CPU energy comparison
- [x] Carbon intensity scenario analysis
- [x] Published findings and individual results

### Phase 5 - MCP integration

- [ ] Configure VictoriaMetrics MCP server
- [ ] Connect an AI agent
- [ ] Validate read-only telemetry access
- [ ] Validate historical metric queries
- [ ] Explore cross-signal access capabilities

### Phase 6 - Carbon-aware AI skills

- [ ] Evaluate existing VictoriaMetrics skills
- [ ] Develop sustainability-specific domain knowledge
- [ ] Define measurement interpretation rules
- [ ] Implement evidence-based resource efficiency analysis
- [ ] Handle measurement uncertainty and missing telemetry

### Phase 7 - AI agent validation and demonstration

- [ ] Validate agent responses against experiment results
- [ ] Investigate incorrect or unsupported conclusions
- [ ] Demonstrate comparative workload analysis
- [ ] Demonstrate carbon intensity scenario analysis
- [ ] Document findings and limitations
- [ ] Prepare a reproducible conference demonstration

## Related open-source projects

- [VictoriaStack](https://github.com/VictoriaMetrics/VictoriaStack)
- [VictoriaMetrics](https://github.com/VictoriaMetrics/VictoriaMetrics)
- [VictoriaLogs](https://github.com/VictoriaMetrics/VictoriaLogs)
- [VictoriaTraces](https://github.com/VictoriaMetrics/VictoriaTraces)
- [VictoriaMetrics Skills](https://github.com/VictoriaMetrics/skills)
- [OpenTelemetry](https://opentelemetry.io/)
- [OpenTelemetry Java Instrumentation](https://github.com/open-telemetry/opentelemetry-java-instrumentation)
- [Kepler](https://github.com/sustainable-computing-io/kepler)
- [RETIT OpenTelemetry Java Agent Extension](https://github.com/RETIT/opentelemetry-javaagent-extension)
- [Green Software Foundation](https://greensoftware.foundation/)
- [Software Carbon Intensity Specification](https://sci.greensoftware.foundation/)

## License

This project's original source code is licensed under the
Apache License 2.0.

Third-party components remain subject to their respective
licenses.

The locally adapted VictoriaStack configuration files are
excluded from this repository pending upstream licensing
clarification.

