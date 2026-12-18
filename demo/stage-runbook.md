
# Conference Stage Runbook

## Demo objective

Demonstrate how an AI agent can investigate Java application
resource efficiency and sustainability using OpenTelemetry,
VictoriaMetrics, MCP and specialized agent skills.

The central question:

"Did optimizing my Java application actually make it more sustainable?"

## Demo duration

Target: 7–10 minutes.

| Section | Duration |
|---|---:|
| Introduce the Java application | 1 min |
| Run baseline and optimized workloads | 2–3 min |
| Show observability data | 1 min |
| AI resource investigation | 2 min |
| Carbon and SCI investigation | 1–2 min |
| Generate dashboard | 1 min |

## Before going on stage

### Environment

- Apple Silicon MacBook
- OrbStack running
- Kubernetes enabled
- VictoriaStack configuration available
- Java image and dependencies cached
- Kepler Helm chart available locally
- Claude Desktop installed
- Both agent skills enabled
- VictoriaMetrics MCP connection tested

### Verify the environment

```bash
cd ~/java-carbon-aware-agent/demo

./preflight.sh
./start.sh
./status.sh
```

Do this before the presentation, not in front of the audience.

### Check the AI agent

Open Claude Desktop and verify:

- `victoriametrics-local` MCP connection is available.
- `victoriametrics-query` skill is enabled.
- `carbon-aware-java` skill is enabled.

## Live presentation

### 1. Introduce the application

Explain that the application processes the same transaction dataset
using two implementations.

Baseline:
- Repeated processing and unnecessary allocations.

Optimized:
- More efficient processing and reduced allocations.

Both implementations produce equivalent functional results.

### 2. Execute the workloads

```bash
cd ~/java-carbon-aware-agent/demo

./run.sh
```

The script:

1. Checks infrastructure readiness.
2. Executes 30 seconds of warm-up.
3. Processes 1,000 baseline requests.
4. Collects application and host telemetry.
5. Executes 30 seconds of optimized warm-up.
6. Processes 1,000 optimized requests.
7. Collects telemetry.
8. Validates request accounting.
9. Produces a comparison and exact timestamps.

Record the generated RUN_ID from the output.

### 3. Show the observability infrastructure

Open:

- VictoriaMetrics: http://127.0.0.1:8428/vmui/
- VictoriaLogs: http://127.0.0.1:9428/select/vmui/
- VictoriaTraces: http://127.0.0.1:10428/select/vmui/

Highlight:

- Java application metrics.
- RETIT resource demand metrics.
- JVM metrics.
- Host CPU power and energy.
- Kepler Kubernetes metrics.
- Synthetic carbon intensity scenarios.

Explain that Kepler uses a fake power meter in this reference setup.

### 4. Generate the AI prompts

Replace RUN_ID with the identifier produced by `run.sh`.

```bash
./prompts.sh RUN_ID
```

Copy the first prompt:

```bash
pbcopy < runtime/runs/RUN_ID/01-resource-efficiency.txt
```

Open a fresh Claude conversation and submit it.

The agent should independently retrieve the relevant telemetry
using VictoriaMetrics MCP and compare the two implementations.

### 5. Investigate carbon emissions

Copy and submit the second prompt:

```bash
pbcopy < runtime/runs/RUN_ID/02-carbon-investigation.txt
```

Expected discussion:

- Host CPU energy is not application energy.
- Carbon intensity values are synthetic.
- Hypothetical operational emissions can be calculated.
- The available data does not establish an application
  carbon footprint or a complete SCI score.

### 6. Generate the dashboard

Copy and submit the third prompt:

```bash
pbcopy < runtime/runs/RUN_ID/03-dashboard.txt
```

Show the generated visualization.

Highlight:

- Resource efficiency improvements.
- Throughput and latency.
- Conflicting performance indicators.
- Host energy measurement boundaries.
- Hypothetical carbon scenarios.

## Expected findings

The reference experiment produced:

| Metric | Baseline | Optimized |
|---|---:|---:|
| RETIT CPU per request | 3.069 ms | 1.217 ms |
| Heap allocation per request | 11.373 MiB | 4.921 MiB |
| JVM process CPU | 4.040 s | 2.170 s |
| Host CPU energy | 83.559 J | 69.862 J |

These are reference results, not guaranteed results for
every execution.

The reference run also showed a P95 latency regression,
despite improvements in mean latency and resource consumption.

Discuss this rather than hiding it.

## Fallback plan

### If the infrastructure fails

Do not spend presentation time troubleshooting Kubernetes.

Use:
- Previously archived enriched experiment results.
- The generated dashboard PDF.
- Screenshots of VictoriaMetrics.
- A recorded Claude agent interaction.

Clearly identify archived results as historical.

### If MCP is unavailable

Use the previously generated dashboard and explain
the intended MCP query workflow.

Do not claim that a live agent investigation occurred.

### If telemetry is missing

Do not generate carbon calculations from zero or stale values.

Use archived results and explain the limitation.

### If dashboard generation fails

Use the previously exported PDF dashboard.

## Important scientific limitations

Always distinguish:

- Application CPU time from host CPU energy.
- Allocated memory from retained memory.
- Measured energy from simulated energy.
- Synthetic carbon intensity from real grid data.
- Hypothetical emissions from actual emissions.
- Operational emissions from a complete SCI score.

Do not claim that the optimized implementation has a proven
lower application carbon footprint.

## Shutdown

After the presentation:

```bash
./stop.sh
```

Verify that no managed collector or powermetrics process remains:

```bash
pgrep -fl 'power_collector.py|carbon_publisher.py|powermetrics.*cpu_power|port-forward' || true
```

VictoriaStack storage and experiment results are preserved.

## Final message

The objective is not to claim that an AI agent can magically
calculate the carbon footprint of any application.

It is to demonstrate how developers can combine observability,
application resource measurements, energy telemetry and
AI-assisted reasoning to understand what is measurable,
what can be estimated and what remains unknown.
