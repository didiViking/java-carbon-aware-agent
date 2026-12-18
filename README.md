# Java Carbon-Aware Agent

An experimental, open-source reference architecture for combining Java application observability, resource efficiency, energy telemetry, carbon intensity and AI-assisted analysis.

> Your AI agent knows your CPU usage. Does it know your Java application's carbon footprint?

This project explores how an AI agent can use observability data to understand software resource consumption, evaluate efficiency improvements and estimate operational carbon emissions while respecting the limitations of the available measurements.

The reference telemetry infrastructure runs locally on an Apple M4 laptop using OrbStack. Claude Desktop uses a remotely hosted language model; no cloud-hosted observability backend or external measurement hardware is required.

## Project objectives

- Instrument a Java application with OpenTelemetry.
- Measure application-level resource demand using the RETIT Java Agent Extension.
- Collect Kubernetes resource and simulated energy telemetry using Kepler.
- Collect host CPU power readings using macOS `powermetrics`.
- Introduce controlled carbon-intensity scenarios.
- Compare baseline and optimized Java implementations.
- Expose observability data to an AI agent through the VictoriaMetrics MCP server.
- Combine observability query guidance with sustainability-specific agent knowledge.
- Evaluate the reliability and limitations of AI-assisted carbon analysis.

## Architecture

```mermaid
flowchart TD
    Java["Java application<br/>OpenTelemetry + RETIT"]
    K8s["Kubernetes / OrbStack"]
    Kepler["Kepler<br/>simulated energy metrics"]
    Agent["vmagent"]
    OTel["OpenTelemetry Collector"]
    Power["macOS powermetrics"]
    Python["Python power collector"]
    Carbon["Synthetic carbon intensity"]
    Auth["VMAuth"]
    VM["VictoriaMetrics"]
    VL["VictoriaLogs"]
    VT["VictoriaTraces"]
    MCP["VictoriaMetrics MCP server"]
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

The validated reference versions are recorded in [`versions.env`](versions.env).

| Component | Reference version |
|---|---:|
| Hardware | Apple M4, 24 GB RAM |
| Local infrastructure | OrbStack |
| Kubernetes | v1.33.5 |
| Java | 17 |
| Spring Boot | 3.5.8 |
| OpenTelemetry Java Agent | 2.34.0 |
| OpenTelemetry Collector Contrib | 0.167.0 |
| RETIT Java Agent Extension | 0.1.5-beta |
| Kepler Helm chart / application | 0.14.3 |
| VictoriaMetrics | v1.158.0 |
| vmagent | v1.158.0 |
| VMAuth | v1.158.0 |
| VictoriaLogs | v1.56.0 |
| VictoriaTraces | v0.13.0 |
| VictoriaMetrics MCP server | v1.23.0 |
| AI agent client | Claude Desktop |
| Power collection | macOS `powermetrics` and Python |
| Carbon intensity | Synthetic scenarios |

No separate Prometheus server, Grafana instance or locally hosted LLM is required. The current agent workflow queries VictoriaMetrics metrics through MCP; direct Logs and Traces querying through MCP has not been validated.

## Repository structure

```text
.
├── README.md
├── LICENSE
├── versions.env
├── java-app/
│   ├── Dockerfile
│   ├── pom.xml
│   └── agents/                 # downloaded JARs; not committed
├── kubernetes/
│   ├── java-app.yaml
│   ├── kepler-values.yaml
│   ├── vmagent.yaml
│   ├── images.lock
│   └── charts/
│       └── kepler-helm-0.14.3.tgz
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
├── mcp/
│   └── README.md
├── skills/
│   ├── README.md
│   └── carbon-aware-java/
│       ├── SKILL.md
│       └── agents/
│           └── openai.yaml
├── demo/
│   ├── README.md
│   ├── stage-runbook.md
│   ├── preflight.sh
│   ├── start.sh
│   ├── status.sh
│   ├── run.sh
│   ├── prompts.sh
│   └── stop.sh
└── docs/
    ├── dependencies.md
    └── upgrade-validation.md
```

The `demo/runtime/` directory is created locally by the scripts and should not be committed. It contains temporary logs, PID files, generated prompts and per-run results.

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
| 8 | Version inventory and upgrade guidance | Completed |
| 9 | Reproducible conference demo automation | Implemented; see validation notes |

## Phase 1 — Observability and energy telemetry

The observability backend is based on the [VictoriaStack reference architecture](https://github.com/VictoriaMetrics/VictoriaStack).

The local deployment includes VictoriaMetrics, VictoriaLogs, VictoriaTraces, VMAuth, the OpenTelemetry Collector and vmagent for scraping Kepler metrics.

**Reference VictoriaStack commit:** `7e42e8123126c589847498dbb4e7af944b6fabec`.

Locally adapted VictoriaStack configuration files are not distributed in this repository pending clarification of upstream licensing. Fresh-clone setup therefore requires a separate VictoriaStack checkout and the local configuration described in [`docs/dependencies.md`](docs/dependencies.md).

### Kepler

Kepler provides Kubernetes resource and energy-related telemetry. The reference setup uses Kepler 0.14.3 and packages the official Helm chart locally at `kubernetes/charts/kepler-helm-0.14.3.tgz`.

Because the local Kubernetes environment runs inside OrbStack on Apple Silicon, access to supported hardware energy sensors has not been validated. Kepler therefore uses its fake energy meter. Its energy metrics are labelled `energy_source="fake"`.

These metrics demonstrate the Kubernetes energy telemetry pipeline. They are simulated and are not used to calculate measured energy consumption or carbon emissions.

### macOS power collection

A Python collector reads native macOS `powermetrics` output and publishes power and derived cumulative CPU energy metrics to VictoriaMetrics.

Available metrics include:

```text
macos_cpu_power_watts
macos_gpu_power_watts
macos_ane_power_watts
macos_combined_power_watts
macos_cpu_energy_joules_total
```

Cumulative CPU energy is calculated by multiplying each CPU power reading by its sampling interval and accumulating the resulting energy values.

These measurements describe the host CPU, not an individual application, container or Kubernetes pod. The collector requires administrator authorization.

## Phase 2 — Java application instrumentation

The Spring Boot application exposes two implementations of the same transaction reporting operation.

| Endpoint | Implementation |
|---|---|
| `POST /api/report/baseline` | Parses the JSON payload multiple times and performs separate aggregation operations |
| `POST /api/report/optimized` | Parses the JSON payload once and combines aggregation operations |

Both implementations return identical functional results.

### OpenTelemetry instrumentation

The application uses the OpenTelemetry Java Agent and custom spans to expose HTTP request duration and count, JVM CPU consumption, JVM memory utilization, garbage collection activity, distributed traces and application processing spans.

### RETIT instrumentation

The RETIT Java Agent Extension provides additional resource demand metrics:

```text
io.retit.resource.demand.cpu.ms
io.retit.resource.demand.memory.bytes
io.retit.emissions.java.process.cpu.time
```

These metrics allow comparison of instrumented request CPU demand, heap allocation and JVM process CPU consumption.

Heap allocation represents allocated bytes, not retained memory. Request-level CPU measurements have thread-level measurement boundaries and do not necessarily capture work performed by other threads.

## Phase 3 — Carbon intensity scenarios

The project uses four synthetic carbon intensity scenarios.

| Scenario | Carbon intensity (gCO₂e/kWh) |
|---|---:|
| `low_carbon` | 50 |
| `medium_carbon` | 250 |
| `high_carbon` | 500 |
| `very_high_carbon` | 800 |

The carbon intensity publisher exposes `carbon_intensity_gco2e_per_kwh`. All scenarios are labelled `source="synthetic"`. They are controlled experimental inputs rather than real-time electricity grid measurements.

### Operational carbon estimation

Operational emissions can be estimated using:

```text
O = E × I
```

Where `E` is energy consumption in kWh, `I` is carbon intensity in gCO₂e/kWh and `O` is estimated operational emissions in gCO₂e.

For energy expressed in joules and emissions expressed in milligrams:

```text
O (mgCO₂e) = E (J) × I (gCO₂e/kWh) / 3600
```

These estimates apply to the measured host CPU energy boundary. They do not represent the Java application's actual carbon footprint.

## Phase 4 — Resource efficiency experiments

Six controlled experiments were conducted: three baseline runs and three optimized runs.

### Experimental configuration

| Parameter | Value |
|---|---:|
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

| Carbon intensity (gCO₂e/kWh) | Baseline (mgCO₂e) | Optimized (mgCO₂e) |
|---:|---:|---:|
| 50 | 1.651 | 1.123 |
| 250 | 8.255 | 5.613 |
| 500 | 16.510 | 11.225 |
| 800 | 26.416 | 17.960 |

The optimized implementation demonstrated lower application resource demand and lower observed host CPU energy consumption during these experiments. The host energy difference cannot be attributed exclusively to the Java application.

Detailed findings: [`experiments/findings/01-baseline-vs-optimized.md`](experiments/findings/01-baseline-vs-optimized.md).

## Phase 5 — AI agent integration via MCP

The VictoriaMetrics MCP server connects Claude Desktop to the existing local VictoriaMetrics instance.

```mermaid
flowchart LR
    User <--> Claude["Claude Desktop"]
    Claude <-->|MCP / stdio| MCP["VictoriaMetrics MCP server"]
    MCP <-->|MetricsQL / HTTP API| VM["VictoriaMetrics"]
```

No additional telemetry backend is required.

The agent successfully demonstrated MetricsQL query execution, independent metric discovery, historical telemetry retrieval, experimental result reconstruction, operational carbon estimation, identification of synthetic and simulated telemetry, recognition of measurement and attribution limitations, and understanding of the distinction between operational carbon estimation and a complete SCI calculation.

### Metric discovery

Without being provided metric names, the agent discovered 90 metric names.

| Telemetry category | Names discovered |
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

The agent selected a different JVM CPU metric from the original experiment methodology, producing a small discrepancy in the optimized run. This illustrates the importance of consistent metric selection and authoritative metric semantics.

### AI-assisted carbon estimation

Without being given the carbon estimation formula, the agent calculated:

| Carbon intensity (gCO₂e/kWh) | Baseline (mgCO₂e) | Optimized (mgCO₂e) |
|---:|---:|---:|
| 50 | 1.705 | 1.222 |
| 250 | 8.526 | 6.108 |
| 500 | 17.052 | 12.216 |
| 800 | 27.283 | 19.546 |

These results represent the first experimental pair rather than the median across all six experiments.

The agent correctly identified that host CPU energy cannot be directly attributed to the Java application, Kepler energy metrics are simulated, carbon intensity values are synthetic, and the available telemetry cannot establish the application's actual carbon footprint or full SCI score.

## Phase 6 — Observability and carbon-aware skills

The project combines two complementary skills with the existing MCP connection:

| Skill | Responsibility |
|---|---|
| `victoriametrics-query` | Metric discovery, MetricsQL query construction and observability analysis |
| `carbon-aware-java` | Resource demand, energy and carbon semantics, measurement boundaries and SCI interpretation |

The upstream [VictoriaMetrics skills](https://github.com/VictoriaMetrics/skills) repository is reused without modification. Its query skill uses curl in its examples; during validation, Claude used it for guidance and executed telemetry queries through MCP instead.

The custom [carbon-aware Java skill](skills/carbon-aware-java/SKILL.md) contains methodology and interpretation guidance, not experimental results. It distinguishes measured, derived, simulated and synthetic data and guides the agent toward evidence-based conclusions.

Both skills were successfully loaded together when explicitly requested. Automatic selection of the custom skill was also demonstrated with a natural-language developer question. Automatic selection of both skills together was not demonstrated.

See [skill installation and validation](skills/README.md).

## Phase 7 — End-to-end agent validation

A new Claude conversation was started with a natural developer question, without naming skills, metrics, formulas, tools or experiment timestamps:

> I've optimized my Java application to reduce unnecessary processing and memory allocation. Can you investigate whether my changes actually made the application more sustainable, using the available observability data?

The agent automatically selected `carbon-aware-java` and queried VictoriaMetrics through MCP.

### Independent analysis versus controlled experiments

The agent identified six workload bursts from request counters. Its inferred windows included warm-up traffic and idle periods and did not reproduce the exact fixed-work experiment boundaries.

| Metric | Controlled experiments | Exploratory agent analysis |
|---|---:|---:|
| Request-thread CPU per request | -53.8% | -59.5% |
| Heap allocation per request | -56.7% | -56.7% |
| JVM process CPU per request | -45.5% | -46.6% |
| Host CPU energy per request | -32.0% | approximately -23% |

The controlled runs used 1,000 successful requests each. The agent incorrectly inferred time-limited workloads from the broader traffic windows. Its estimates are exploratory, not replacements for the archived controlled results.

### Scientific reasoning

In a follow-up question, the agent verified that synthetic intensity remained constant over its selected windows, calculated hypothetical operational emissions per request, and explained why these figures do not establish an application carbon footprint or a full SCI score.

| Data category | Examples |
|---|---|
| Measured telemetry | Host CPU power samples, request CPU time, allocation and HTTP counters |
| Derived | Integrated host CPU energy, counter deltas, energy per request |
| Simulated | Kepler energy and power from the fake meter |
| Synthetic | Four carbon intensity scenarios |
| Hypothetical | Operational emissions calculated from host CPU energy and synthetic intensity |

The agent correctly rejected unsupported application-level attribution. Remaining interpretation caveats include distinguishing simulated Kepler energy from CPU-time metrics, treating negative idle-adjusted estimates as evidence of unreliable attribution rather than negative physical energy, and recognizing that a validated estimation model can support energy attribution without necessarily requiring direct per-container sensors.

### On-demand dashboard generation

The agent generated a visual dashboard from its exploratory telemetry analysis, including resource comparisons, host power, an idle reference, hypothetical emissions scenarios and measurement limitations. No Grafana deployment was required.

### Outcome

The end-to-end metrics workflow was validated: a developer can ask a sustainability question, retrieve telemetry through MCP, apply domain-specific guidance and obtain an evidence-based analysis or visual summary.

The agent still needs authoritative experiment metadata for exact reconstruction and human review of scientific conclusions.

Historical telemetry is retained for seven days in the reference environment. Archived result files are preserved independently; they are not automatically accessible to the agent through the metrics MCP connection.

## Phase 8 — Version management and reproducibility

The project maintains a pinned reference environment rather than automatically upgrading dependencies.

- [`versions.env`](versions.env) records reference component versions and experiment parameters.
- [`kubernetes/images.lock`](kubernetes/images.lock) records inspected image references and local identifiers.
- [`kubernetes/charts/kepler-helm-0.14.3.tgz`](kubernetes/charts/kepler-helm-0.14.3.tgz) contains the official Kepler chart used by the reference setup.
- [`docs/dependencies.md`](docs/dependencies.md) documents external artifacts, checksums and VictoriaStack requirements.
- [`docs/upgrade-validation.md`](docs/upgrade-validation.md) describes the upgrade and regression-validation process.

Image digests and local image IDs describe the inspected reference environment. A locally built Java image ID is machine-specific; a fresh installation must rebuild the image. See the dependency documentation for the distinction between a pinned reference environment and a portable offline installation.

## Phase 9 — Reproducible conference demo

The `demo/` directory contains scripts and instructions for running the reference workflow:

| Script | Purpose |
|---|---|
| `preflight.sh` | Checks local prerequisites, versions, chart checksum and required images |
| `start.sh` | Starts VictoriaStack, installs Kepler from the local chart, restores vmagent and Java, and starts telemetry publishers |
| `status.sh` | Checks endpoints, Kubernetes workloads, managed processes and telemetry freshness |
| `run.sh` | Executes baseline and optimized fixed-work workloads and collects enriched telemetry |
| `prompts.sh` | Generates timestamp-aware prompts for the AI investigation and dashboard |
| `stop.sh` | Stops managed processes and lab services while preserving experiment results and VictoriaStack storage |

Start with [`demo/README.md`](demo/README.md). The conference execution sequence and fallback plan are in [`demo/stage-runbook.md`](demo/stage-runbook.md).

### Reference workflow

After obtaining the external dependencies described in [`docs/dependencies.md`](docs/dependencies.md), run from the repository root:

```bash
cd demo
./preflight.sh
./start.sh
./status.sh
```

Execute a fresh baseline-versus-optimized comparison:

```bash
./run.sh
```

The script uses the reference workload defaults recorded in `versions.env`, validates request accounting and telemetry, and creates a timestamped run directory under `demo/runtime/runs/`.

Generate prompts for a completed run:

```bash
./prompts.sh RUN_ID
```

Use the generated prompts in Claude Desktop with the configured VictoriaMetrics MCP server and the two skills. The prompts provide exact experiment timestamps so the agent does not need to infer workload windows from unrelated traffic.

Shut down the lab:

```bash
./stop.sh
```

The scripts were developed and exercised on the reference Apple Silicon/OrbStack environment. Shell syntax and the reference startup, status, workload, prompt-generation and shutdown paths were tested during development. A fresh-clone installation on an unrelated machine has not been independently validated. The local VictoriaStack configuration and Java instrumentation JARs must be obtained separately.

The conference runbook recommends prestarting and validating the environment before going on stage. The fallback is to use archived experiment results, a dashboard export and a recorded agent interaction, clearly identifying them as historical rather than live results.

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

- `O` is operational emissions.
- `M` is allocated embodied emissions.
- `R` is the functional unit.
- `E` is energy consumption.
- `I` is carbon intensity.

This project explores operational carbon estimation and resource efficiency using requests as a functional unit.

A complete application-level SCI calculation is not currently supported because application-specific energy attribution has not been established, carbon intensity values are synthetic, and embodied emissions are not included.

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
- Published experiment result files preserve validated findings independently of telemetry retention.
- MCP access and skill instructions do not guarantee correct metric interpretation.
- Inferred workload windows can include warm-up and idle periods; use recorded experiment metadata for formal comparisons.
- Disabling selected MCP tools does not establish a strict read-only security boundary.
- The AI agent uses a remotely hosted language model.
- A complete application-level SCI score is outside the current measurement capabilities.
- The reference setup depends on external VictoriaStack configuration and downloaded Java agent artifacts; see `docs/dependencies.md`.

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
