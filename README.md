# Java Carbon-Aware Agent

An experimental, open-source reference architecture for combining Java application observability, resource efficiency, energy telemetry, carbon intensity and AI-assisted analysis.

## Motivation

Your AI agent knows your CPU usage. Does it know your Java application's carbon footprint?

This project explores how an AI agent can use observability data to understand software resource consumption, evaluate efficiency improvements and estimate operational carbon emissions while respecting the limitations of the available measurements.

The entire telemetry infrastructure runs on an Apple M4 laptop, without requiring external hardware or cloud-hosted observability infrastructure.

## Project objectives

- Instrument a Java application with OpenTelemetry.
- Measure application-level resource demand using RETIT.
- Collect Kubernetes resource and simulated energy telemetry using Kepler.
- Collect host CPU power readings using macOS powermetrics.
- Introduce carbon intensity scenarios.
- Compare baseline and optimized Java implementations.
- Expose observability data to an AI agent through MCP.
- Integrate existing observability skills with sustainability-specific knowledge.
- Evaluate the reliability of AI-assisted carbon analysis.

## Architecture

```mermaid
flowchart TD
    Java["Java Application<br/>OpenTelemetry + RETIT"]
    K8s["Kubernetes / OrbStack"]
    Kepler["Kepler<br/>Simulated energy metrics"]
    Agent["vmagent"]
    OTel["OpenTelemetry Collector"]
    Power["macOS powermetrics"]
    Python["Python Power Collector"]
    Carbon["Synthetic Carbon Intensity"]
    Auth["VMAuth"]
    VM["VictoriaMetrics"]
    VL["VictoriaLogs"]
    VT["VictoriaTraces"]
    MCP["VictoriaMetrics MCP Server"]
    Claude["Claude Desktop"]
    QuerySkill["victoriametrics-query"]
    CarbonSkill["carbon-aware-java"]

    K8s --> Java
    K8s --> Kepler
    Java -->|OTLP| OTel
    Kepler --> Agent
    Agent --> Auth
    Power --> Python
    Python --> Auth
    Carbon --> Auth
    OTel --> Auth
    Auth --> VM
    Auth --> VL
    Auth --> VT
    VM <--> MCP
    MCP <--> Claude
    QuerySkill -.-> Claude
    CarbonSkill -.-> Claude
```

## Technology stack

| Component | Technology / Version |
|---|---|
| Hardware | Apple M4, 24 GB RAM |
| Local infrastructure | OrbStack |
| Kubernetes | v1.33.5 |
| Java | 17 |
| Spring Boot | 3.5.8 |
| OpenTelemetry Java Agent | 2.34.0 |
| OpenTelemetry Collector Contrib | 0.167.0 |
| RETIT Java Agent Extension | 0.1.5-beta |
| Kepler | Helm chart 0.14.3 |
| VictoriaMetrics | v1.158.0 |
| vmagent | v1.158.0 |
| VMAuth | v1.158.0 |
| VictoriaLogs | v1.56.0 |
| VictoriaTraces | v0.13.0 |
| VictoriaMetrics MCP Server | v1.23.0 |
| AI agent client | Claude Desktop |
| Power collection | macOS powermetrics and Python |
| Carbon intensity | Synthetic scenarios |

The telemetry infrastructure and MCP server run locally. Claude Desktop uses a remotely hosted language model.

No separate Prometheus server, Grafana instance or locally hosted LLM is required.

## Repository structure

```text
.
├── README.md
├── LICENSE
├── java-app/
├── kubernetes/
│   ├── java-app.yaml
│   ├── kepler-values.yaml
│   └── vmagent.yaml
├── power-metrics/
│   └── power_collector.py
├── carbon-intensity/
│   ├── carbon_publisher.py
│   └── data/
│       └── carbon_scenarios.csv
├── experiments/
│   ├── generate_dataset.py
│   ├── run_workload.py
│   ├── collect_telemetry.py
│   ├── data/
│   ├── findings/
│   └── results/
│       └── baseline-vs-optimized/
├── mcp/
│   └── README.md
└── skills/
    ├── README.md
    └── carbon-aware-java/
        ├── SKILL.md
        └── agents/
            └── openai.yaml
```

## Implementation roadmap

| Phase | Description | Status |
|---|---|---|
| 1 | Local observability infrastructure and energy telemetry | Completed |
| 2 | Java application instrumentation and Kubernetes deployment | Completed |
| 3 | Carbon intensity scenarios and operational carbon estimation | Completed |
| 4 | Resource efficiency experiments | Completed |
| 5 | AI agent integration via MCP | Completed |
| 6 | VictoriaMetrics skills and carbon-aware agent knowledge | Completed |
| 7 | End-to-end agent validation | Completed |

## Phase 1 — Observability and energy telemetry

The observability backend is based on the VictoriaStack reference architecture.

The local deployment includes:

- VictoriaMetrics for metrics.
- VictoriaLogs for logs.
- VictoriaTraces for distributed traces.
- VMAuth for routing telemetry.
- OpenTelemetry Collector for OTLP ingestion.
- vmagent for scraping Kepler metrics.

Upstream repository:

https://github.com/VictoriaMetrics/VictoriaStack

Reference commit:

`7e42e8123126c589847498dbb4e7af944b6fabec`

Locally adapted VictoriaStack configuration files are excluded from this repository pending clarification of upstream licensing.

### Kepler

Kepler provides Kubernetes resource and energy-related telemetry.

Because the local Kubernetes environment runs inside OrbStack on Apple Silicon, direct access to supported hardware energy sensors has not been validated.

Kepler therefore uses its fake energy meter.

All Kepler energy metrics are explicitly labelled:

```text
energy_source="fake"
```

These metrics demonstrate the Kubernetes energy telemetry pipeline but are not used to calculate actual energy consumption or carbon emissions.

### macOS power collection

A Python collector reads native macOS powermetrics output and publishes power and derived cumulative CPU energy metrics to VictoriaMetrics.

Available metrics include:

```text
macos_cpu_power_watts
macos_gpu_power_watts
macos_ane_power_watts
macos_combined_power_watts
macos_cpu_energy_joules_total
```

Cumulative CPU energy is calculated by multiplying each CPU power reading by its sampling interval and accumulating the resulting energy values.

These measurements describe the host CPU, not an individual application, container or Kubernetes pod.

## Phase 2 — Java application instrumentation

The Spring Boot application exposes two implementations of the same transaction reporting operation.

| Endpoint | Implementation |
|---|---|
| POST /api/report/baseline | Parses the JSON payload multiple times and performs separate aggregation operations |
| POST /api/report/optimized | Parses the JSON payload once and combines aggregation operations |

Both implementations return identical functional results.

### OpenTelemetry instrumentation

The application uses the OpenTelemetry Java Agent and custom spans to expose:

- HTTP request duration and count.
- JVM CPU consumption.
- JVM memory utilization.
- Garbage collection activity.
- Distributed traces.
- Application processing spans.

### RETIT instrumentation

The RETIT Java Agent Extension provides additional resource demand metrics:

```text
io.retit.resource.demand.cpu.ms
io.retit.resource.demand.memory.bytes
io.retit.emissions.java.process.cpu.time
```

These metrics allow us to compare instrumented request CPU demand, heap allocation and JVM process CPU consumption.

Heap allocation represents allocated bytes, not retained memory.

Request-level CPU measurements do not necessarily capture work performed by other threads.

## Phase 3 — Carbon intensity scenarios

The project uses four synthetic carbon intensity scenarios.

| Scenario | Carbon intensity (gCO2e/kWh) |
|---|---:|
| low_carbon | 50 |
| medium_carbon | 250 |
| high_carbon | 500 |
| very_high_carbon | 800 |

The carbon intensity publisher exposes these scenarios through:

```text
carbon_intensity_gco2e_per_kwh
```

All scenarios are labelled:

```text
source="synthetic"
```

They are controlled experimental inputs rather than real-time electricity grid measurements.

### Operational carbon estimation

Operational carbon emissions can be estimated using:

```text
O = E × I
```

Where:

- E is energy consumption in kWh.
- I is carbon intensity in gCO2e/kWh.
- O is estimated operational emissions in gCO2e.

For energy expressed in joules and emissions expressed in milligrams:

```text
O (mgCO2e) = E (J) × I (gCO2e/kWh) / 3600
```

These estimates apply to the measured host CPU energy boundary.

They do not represent the Java application's actual carbon footprint.

## Phase 4 — Resource efficiency experiments

Six validated experiments were conducted to compare the baseline and optimized implementations.

### Experimental configuration

| Parameter | Value |
|---|---|
| Baseline runs | 3 |
| Optimized runs | 3 |
| Transactions per request | 10,000 |
| Successful requests per run | 1,000 |
| Transactions processed per run | 10,000,000 |
| Dataset seed | 42 |
| Concurrency | 1 |
| Warm-up | 30 seconds |
| OpenTelemetry metric export interval | 1 second |

Both implementations process identical input data and return equivalent results.

### Experimental results

Median values across three runs per implementation:

| Metric | Baseline | Optimized | Change |
|---|---:|---:|---:|
| Execution duration | 12.710 s | 10.817 s | -14.9% |
| Throughput | 78.676 req/s | 92.450 req/s | +17.5% |
| Mean latency | 12.644 ms | 10.748 ms | -15.0% |
| P50 latency | 7.572 ms | 6.305 ms | -16.7% |
| P95 latency | 48.064 ms | 46.337 ms | -3.6% |
| RETIT CPU per request | 3.093 ms | 1.428 ms | -53.8% |
| Heap allocation per request | 11.373 MiB | 4.921 MiB | -56.7% |
| JVM process CPU time | 4.310 s | 2.350 s | -45.5% |
| Host CPU energy | 118.870 J | 80.822 J | -32.0% |

### Estimated operational emissions

Based on median host CPU energy consumption:

| Carbon intensity (gCO2e/kWh) | Baseline (mgCO2e) | Optimized (mgCO2e) |
|---:|---:|---:|
| 50 | 1.651 | 1.123 |
| 250 | 8.255 | 5.613 |
| 500 | 16.510 | 11.225 |
| 800 | 26.416 | 17.960 |

The optimized implementation demonstrated lower application resource demand and lower observed host CPU energy consumption during these experiments.

The host energy difference cannot be attributed exclusively to the Java application.

Detailed findings:

[Baseline vs. optimized experiments](experiments/findings/01-baseline-vs-optimized.md)

## Phase 5 — AI agent integration via MCP

The VictoriaMetrics MCP Server connects Claude Desktop to the existing local VictoriaMetrics instance.

```mermaid
flowchart LR
    User["User"] <--> Claude["Claude Desktop"]
    Claude <-->|MCP / stdio| MCP["VictoriaMetrics MCP Server"]
    MCP <-->|MetricsQL / HTTP API| VM["VictoriaMetrics"]
```

No additional telemetry backend is required.

### Validation

The agent successfully demonstrated:

- MetricsQL query execution.
- Independent metric discovery.
- Historical telemetry retrieval.
- Experimental result reconstruction.
- Operational carbon estimation.
- Identification of synthetic and simulated telemetry.
- Recognition of measurement and attribution limitations.
- Understanding of the distinction between operational carbon estimation and a complete SCI calculation.

### Metric discovery

Without being provided metric names, the agent discovered 90 metrics.

| Telemetry category | Metrics discovered |
|---|---:|
| OpenTelemetry HTTP and JVM | 17 |
| RETIT | 3 |
| Kepler | 17 |
| macOS power and energy | 6 |
| Carbon intensity | 1 |
| Other infrastructure and test metrics | 46 |
| Total | 90 |

Metric discovery establishes the availability of metric names, not necessarily active ingestion.

### Historical experiment reconstruction

The agent retrieved historical telemetry for the first baseline and optimized experiment pair.

| Metric | Baseline | Optimized |
|---|---:|---:|
| Requests | 1,000 | 1,000 |
| RETIT CPU per request | 3.337 ms | 1.024 ms |
| Heap allocation per request | 11.374 MiB | 4.921 MiB |
| Host CPU energy | 122.772 J | 87.955 J |

These values matched the independently collected experimental results within rounding precision.

The agent selected a different JVM CPU metric from the original experiment methodology, producing a small discrepancy in the optimized run.

This illustrates the importance of consistent metric selection and authoritative metric semantics.

### AI-assisted carbon estimation

Without being given the carbon estimation formula, the agent calculated:

| Carbon intensity (gCO2e/kWh) | Baseline (mgCO2e) | Optimized (mgCO2e) |
|---:|---:|---:|
| 50 | 1.705 | 1.222 |
| 250 | 8.526 | 6.108 |
| 500 | 17.052 | 12.216 |
| 800 | 27.283 | 19.546 |

These results represent the first experimental pair rather than the median across all six experiments.

The agent correctly identified that:

- Host CPU energy cannot be directly attributed to the Java application.
- Kepler energy metrics are simulated.
- Carbon intensity values are synthetic.
- The available telemetry cannot establish the application's actual carbon footprint or full SCI score.

### Lessons learned

Access to observability data does not automatically guarantee correct interpretation.

The validation identified several areas requiring additional domain-specific knowledge:

- Metric semantics and authoritative units.
- Counter snapshots and reset detection.
- Consistent unit conversions.
- Historical measurement windows.
- Energy attribution and measurement boundaries.
- Distinguishing measured, derived, simulated and synthetic data.
- Operational carbon estimation versus full SCI calculation.

Direct logs and traces access through MCP has not been validated. The current carbon-aware workflow uses metrics.

Detailed installation, configuration and validation:

[MCP integration documentation](mcp/README.md)

## Phase 6 — Observability and carbon-aware skills

The project combines two complementary skills with the existing MCP connection:

| Skill | Responsibility |
|---|---|
| `victoriametrics-query` | Metric discovery, MetricsQL query construction and observability analysis |
| `carbon-aware-java` | Resource demand, energy and carbon semantics, measurement boundaries and SCI interpretation |

The upstream [VictoriaMetrics skills](https://github.com/VictoriaMetrics/skills) repository is reused without modification. Its query skill uses curl in its examples; during validation, Claude used it for guidance and executed telemetry queries through MCP instead.

The custom [carbon-aware Java skill](skills/carbon-aware-java/SKILL.md) contains methodology and interpretation guidance, not experimental results. It distinguishes measured, derived, simulated and synthetic data and guides the agent toward evidence-based conclusions.

Both skills were successfully loaded together when explicitly requested. No additional telemetry backend or local model was required.

See [skill installation and validation](skills/README.md).

## Phase 7 — End-to-end agent validation

A new Claude conversation was started with a natural developer question, without naming skills, metrics, formulas, tools or experiment timestamps:

> I've optimized my Java application to reduce unnecessary processing and memory allocation. Can you investigate whether my changes actually made the application more sustainable, using the available observability data?

The agent automatically selected `carbon-aware-java` and queried VictoriaMetrics through MCP. Automatic selection of both skills was not demonstrated; explicit selection of both had already been validated.

### Independent analysis versus controlled experiments

The agent identified six workload bursts from request counters. Its inferred windows included warm-up traffic and idle periods and did not reproduce the exact fixed-work experiment boundaries.

| Metric | Controlled experiments | Exploratory agent analysis |
|---|---:|---:|
| Request-thread CPU per request | -53.8% | -59.5% |
| Heap allocation per request | -56.7% | -56.7% |
| JVM process CPU per request | -45.5% | -46.6% |
| Host CPU energy per request | -32.0% | approximately -23% |

The controlled runs used 1,000 successful requests each. The agent incorrectly inferred time-limited workloads from the broader traffic windows. Its estimates are exploratory, not replacements for the archived controlled results. The JVM and host energy exploratory comparisons also used fewer runs than the controlled comparison.

### Scientific reasoning

In a follow-up question, the agent verified that synthetic intensity remained constant over its selected windows, calculated hypothetical operational emissions per request, and explained why these figures do not establish an application carbon footprint or a full SCI score.

| Data category | Examples |
|---|---|
| Measured telemetry | Host CPU power samples, request CPU time, allocation and HTTP counters |
| Derived | Integrated host CPU energy, counter deltas, energy per request |
| Simulated | Kepler energy and power from the fake meter |
| Synthetic | Four carbon intensity scenarios |
| Hypothetical | Operational emissions calculated from host CPU energy and synthetic intensity |

The agent correctly rejected unsupported application-level attribution. Its exploratory host power windows were close to background power; this does not invalidate the observed host energy differences in the controlled experiments, but neither comparison establishes application-specific energy savings.

Remaining interpretation caveats include distinguishing simulated Kepler energy from CPU-time metrics, treating negative idle-adjusted estimates as evidence of unreliable attribution rather than negative physical energy, and recognizing that a validated estimation model can support energy attribution without direct per-container sensors.

### On-demand dashboard generation

The agent also generated a visual dashboard from its exploratory telemetry analysis, including resource comparisons, host power, an idle reference, hypothetical emissions scenarios and measurement limitations. No Grafana deployment was required.

### Outcome

The end-to-end metrics workflow was validated: a developer can ask a sustainability question, retrieve telemetry through MCP, apply domain-specific guidance and obtain an evidence-based analysis or visual summary. The agent still needs authoritative experiment metadata for exact reconstruction and human review of scientific conclusions.

The conference demo can use fresh telemetry or transparently present archived experiment results. Historical telemetry is retained for seven days; archived result files are not automatically accessible to the agent through the metrics MCP connection.

## Running the lab

### Prerequisites

- macOS on Apple Silicon.
- OrbStack with Kubernetes enabled.
- Docker and Docker Compose.
- kubectl and Helm.
- Java 17 and Maven.
- Python 3.
- Claude Desktop for the MCP integration.

### 1. Start the observability backend

Use the upstream VictoriaStack reference architecture with local configuration adaptations.

The lab expects the following endpoints:

| Service | Endpoint |
|---|---|
| VictoriaMetrics | http://127.0.0.1:8428 |
| VMAuth | http://127.0.0.1:8427 |
| VictoriaLogs | http://127.0.0.1:9428 |
| VictoriaTraces | http://127.0.0.1:10428 |
| OTLP HTTP receiver | http://127.0.0.1:4318 |

Kubernetes workloads reach the host endpoints through `host.internal`.

The locally adapted VictoriaStack configuration is not currently distributed with this repository.

### 2. Deploy Kepler and vmagent

```bash
helm upgrade --install kepler \
  oci://quay.io/sustainable-computing-io/charts/kepler \
  --version 0.14.3 \
  --namespace kepler \
  --create-namespace \
  --kube-context orbstack \
  -f kubernetes/kepler-values.yaml

kubectl --context orbstack apply \
  -f kubernetes/vmagent.yaml
```

### 3. Start the host power collector

In a separate terminal:

```bash
cd power-metrics

sudo "$(command -v python3)" -u power_collector.py
```

### 4. Start the carbon intensity publisher

In a separate terminal:

```bash
cd carbon-intensity

python3 -u carbon_publisher.py
```

### 5. Build the Java application

Download the OpenTelemetry Java Agent and RETIT extension from their respective upstream release repositories.

Place the binaries under:

```text
java-app/agents/opentelemetry-javaagent.jar
java-app/agents/retit-extension.jar
```

Build the application and container image:

```bash
cd java-app

mvn clean package

docker --context orbstack build \
  --platform linux/arm64 \
  -t carbon-aware-java:0.1.0 .
```

### 6. Deploy the application

From the repository root:

```bash
kubectl --context orbstack create namespace green-java \
  --dry-run=client -o yaml | kubectl --context orbstack apply -f -

kubectl --context orbstack apply \
  -f kubernetes/java-app.yaml

kubectl --context orbstack -n green-java \
  set env deployment/carbon-aware-java \
  OTEL_METRIC_EXPORT_INTERVAL=1000

kubectl --context orbstack -n green-java \
  rollout status deployment/carbon-aware-java
```

Expose the application locally:

```bash
kubectl --context orbstack -n green-java \
  port-forward svc/carbon-aware-java 8080:8080
```

### 7. Generate the experimental dataset

```bash
cd experiments

python3 generate_dataset.py --count 10000 --seed 42
```

### 8. Run the experiments

```bash
python3 run_workload.py \
  --mode baseline \
  --count 10000 \
  --seed 42 \
  --warmup 30 \
  --requests 1000
```

```bash
python3 run_workload.py \
  --mode optimized \
  --count 10000 \
  --seed 42 \
  --warmup 30 \
  --requests 1000
```

Allow telemetry export to complete before collecting the corresponding measurements.

```bash
python3 collect_telemetry.py path/to/result-file.json
```

Repeat each implementation three times for comparison with the published experimental findings.

### 9. Configure the MCP server

Follow the instructions in:

[MCP integration documentation](mcp/README.md)

Once connected, Claude Desktop can discover metrics, execute MetricsQL queries and retrieve historical telemetry from the local VictoriaMetrics instance.

### 10. Install the agent skills

Follow [skill installation and validation](skills/README.md) to package and upload the upstream query skill and the custom carbon-aware Java skill into Claude Desktop.

Start a new conversation and ask the natural-language question in Phase 7. For formal comparisons, supply the exact run start, end and telemetry-ready timestamps and expected request count from the experiment result files.

## Example MetricsQL queries

### Kepler scrape availability

```promql
up{job="kepler"}
```

### Simulated Kubernetes pod power

```promql
kepler_pod_cpu_watts{energy_source="fake"}
```

### Host CPU power

```promql
macos_cpu_power_watts
```

### Host CPU energy over five minutes in kWh

```promql
increase(macos_cpu_energy_joules_total[5m]) / 3600000
```

### JVM CPU utilization

```promql
{__name__="jvm.cpu.recent_utilization",
 "deployment.environment.name"="kubernetes"} * 100
```

### RETIT CPU demand per request

```promql
sum(
  rate({
    __name__="io.retit.resource.demand.cpu.ms",
    "deployment.environment.name"="kubernetes",
    "http.route"=~"/api/report/.*"
  }[5m])
) by ("http.route")
/
sum(
  rate({
    __name__="http.server.request.duration_count",
    "deployment.environment.name"="kubernetes",
    "http.route"=~"/api/report/.*"
  }[5m])
) by ("http.route")
```

### Synthetic carbon intensity scenarios

```promql
carbon_intensity_gco2e_per_kwh{source="synthetic"}
```

The formal experimental results use historical counter snapshots rather than these exploratory rate queries.

## Software Carbon Intensity

The Software Carbon Intensity specification defines:

```text
SCI = (O + M) / R

O = E × I
```

Where:

- O is operational emissions.
- M is allocated embodied emissions.
- R is the functional unit.
- E is energy consumption.
- I is carbon intensity.

This project explores operational carbon estimation and resource efficiency using requests as a functional unit.

A complete application-level SCI calculation is not currently supported because:

- Application-specific energy attribution has not been established.
- Carbon intensity values are synthetic.
- Embodied emissions are not included.

A defensible energy estimation and allocation methodology could address the energy attribution limitation without necessarily requiring direct per-container energy sensors.

## Limitations

- Experiments were conducted on a single Apple M4 laptop.
- Host CPU power readings do not represent total device power consumption.
- Host CPU energy includes background processes and shared infrastructure.
- Kepler energy metrics are simulated.
- Carbon intensity scenarios are synthetic.
- RETIT request-level CPU measurements have thread-level measurement boundaries.
- The two Java implementations generate different numbers of instrumentation spans.
- Instrumentation overhead has not been independently quantified.
- Experimental results are preliminary and should not be generalized to production environments.
- Historical counter snapshots have sampling and export timing limitations.
- Historical telemetry is subject to the local backend's seven-day retention period.
- Published experiment result files preserve the validated findings independently of telemetry retention.
- MCP access and skill instructions do not guarantee correct metric interpretation.
- Inferred workload windows can include warm-up and idle periods; use recorded experiment metadata for formal comparisons.
- Disabling selected MCP tools does not establish a strict read-only security boundary.
- The AI agent uses a remotely hosted language model.
- A complete application-level SCI score is outside the current measurement capabilities.

## Related projects

- [OpenTelemetry](https://opentelemetry.io/)
- [OpenTelemetry Java Instrumentation](https://github.com/open-telemetry/opentelemetry-java-instrumentation)
- [RETIT OpenTelemetry Java Agent Extension](https://github.com/RETIT/opentelemetry-javaagent-extension)
- [Kepler](https://github.com/sustainable-computing-io/kepler)
- [VictoriaMetrics](https://github.com/VictoriaMetrics/VictoriaMetrics)
- [VictoriaStack](https://github.com/VictoriaMetrics/VictoriaStack)
- [VictoriaMetrics MCP Server](https://github.com/VictoriaMetrics/mcp-victoriametrics)
- [VictoriaMetrics Skills](https://github.com/VictoriaMetrics/skills)
- [Software Carbon Intensity Specification](https://sci.greensoftware.foundation/)

## License

Apache License 2.0.

Third-party components remain subject to their respective licenses.
