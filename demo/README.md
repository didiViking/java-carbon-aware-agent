
# Reproducible Demo

This directory contains the automation for the Java Carbon-Aware
Agent demonstration.

The demo compares two Java implementations, collects application
and host telemetry, and uses an AI agent to investigate resource
efficiency and hypothetical operational carbon emissions.

## Prerequisites

- macOS on Apple Silicon
- OrbStack with Kubernetes enabled
- Docker and kubectl
- Helm
- Java 17 and Maven
- Python 3
- Claude Desktop
- VictoriaMetrics MCP server
- `victoriametrics-query` skill
- `carbon-aware-java` skill

See `../versions.env` for the validated reference versions.

## External dependencies

The reference environment uses a separate VictoriaStack checkout.

Set `VICTORIASTACK_DIR` if it is not located at:

`~/VictoriaStack/deployment`

The Java OpenTelemetry agent and RETIT extension must also
be available under `java-app/agents/`.

See the main project README for their installation instructions.

## Startup

From the repository root:

```bash
cd demo
./preflight.sh
./start.sh
./status.sh
```

Startup checks local dependencies, starts VictoriaStack,
installs Kepler from the packaged Helm chart, restores vmagent
and the Java application, and starts host power and carbon
intensity collection.

## Execute experiments

```bash
./run.sh
```

The default workload uses:

- Dataset: 10,000 transactions per request
- Seed: 42
- Requests: 1,000 per implementation
- Warm-up: 30 seconds
- Concurrency: 1

Baseline and optimized results are saved independently.

Each run includes raw workload results and enriched telemetry.

## Generate AI prompts

List available experiment runs:

```bash
./prompts.sh
```

Generate prompts for a completed run:

```bash
./prompts.sh RUN_ID
```

The generated prompts cover:

1. Resource efficiency investigation
2. Carbon emissions and SCI analysis
3. Dashboard generation

Open a new Claude Desktop conversation and use the generated
prompts with the configured VictoriaMetrics MCP server.

## Status checks

```bash
./status.sh
```

The status script checks service availability, Kubernetes
workloads, managed processes and telemetry freshness.

MCP connectivity and skill activation must be validated
separately in Claude Desktop.

## Shutdown

```bash
./stop.sh
```

The shutdown script stops managed publishers, port forwarding,
the Java deployment, vmagent, Kepler and VictoriaStack containers.

Persistent VictoriaStack storage and experiment results
are preserved.

## Results

Runtime files are stored under:

`demo/runtime/`

Experiment results are stored under:

`experiments/results/`

Do not commit runtime PID files, logs or temporary results.

## Measurement limitations

- RETIT reports request-scoped CPU and allocated memory.
- JVM CPU is process-wide.
- macOS power measurements cover the host CPU, not the Java process.
- Kepler uses the fake power meter in this reference setup.
- Carbon intensity scenarios are synthetic.
- Hypothetical operational emissions are not an application
  carbon footprint or a complete SCI score.

See the main README and upgrade-validation documentation
for methodology and limitations.
