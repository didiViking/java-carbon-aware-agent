# Demo — Java Carbon-Aware Agent

This directory contains the automation scripts for the reproducible Java Carbon-Aware Agent demonstration.

The demo compares baseline and optimized Java implementations, collects application and host telemetry, and uses an AI agent to investigate resource efficiency and hypothetical operational carbon emissions.

## Documentation

There are three documentation entry points, each with a distinct purpose:

| Document | Purpose |
|---|---|
| [`stage-runbook.md`](stage-runbook.md) | Authoritative step-by-step conference presentation procedure |
| [`README.md`](README.md) | Demo prerequisites, installation requirements and script reference |
| [`../README.md`](../README.md) | Overall project architecture, methodology and experimental findings |

**For the conference presentation, follow `stage-runbook.md`.** Do not use this README as an alternative execution procedure.

## Prerequisites

The reference environment requires:

- macOS on Apple Silicon.
- OrbStack with Kubernetes enabled.
- Docker, Docker Compose and kubectl.
- Helm.
- Java 17 and Maven.
- Python 3.
- curl, Git and shasum.
- Administrator authorization for macOS power collection.
- Claude Desktop.
- VictoriaMetrics MCP server.
- `victoriametrics-query` skill.
- `carbon-aware-java` skill.

Reference versions are recorded in [`../versions.env`](../versions.env).

## External dependencies

The demo relies on dependencies that are not all distributed in this repository.

These include:

- A separate VictoriaStack checkout with the required local configuration.
- OpenTelemetry Java Agent JAR.
- RETIT Java Agent Extension JAR.
- Locally available container images.

The official Kepler 0.14.3 Helm chart is included under `../kubernetes/charts/`.

See [`../docs/dependencies.md`](../docs/dependencies.md) for exact versions, checksums, upstream references and installation requirements.

## Automation scripts

| Script | Responsibility |
|---|---|
| `preflight.sh` | Checks local prerequisites, reference versions, checksums and required images |
| `start.sh` | Starts VictoriaStack, Kepler, vmagent, Java and telemetry publishers |
| `status.sh` | Checks service availability, Kubernetes workloads, managed processes and telemetry freshness |
| `run.sh` | Executes baseline and optimized workloads and collects enriched telemetry |
| `prompts.sh` | Generates timestamp-aware prompts for the AI investigation and dashboard |
| `stop.sh` | Stops managed processes and lab services while preserving experiment results and VictoriaStack storage |

All scripts are designed around the validated Apple Silicon and OrbStack reference environment.

## Runtime files

The scripts create a local runtime directory:

```text
runtime/
├── logs/
├── pids/
└── runs/
```

It contains temporary process identifiers, logs, generated prompts and experiment outputs.

Runtime files are not intended for Git publication.

## Measurement boundaries

The demonstration intentionally distinguishes:

- Application request CPU from JVM process CPU.
- Allocated memory from retained memory.
- Host CPU energy from application-specific energy.
- Measured telemetry from derived values.
- Simulated Kepler energy from real hardware measurements.
- Synthetic carbon intensity from real grid data.
- Hypothetical operational emissions from an actual carbon footprint or complete SCI score.

The current Kepler configuration uses the fake energy meter. Host CPU energy is measured at the whole-Mac boundary and cannot be attributed exclusively to the Java application.

## Reproducibility and upgrades

The project maintains a pinned reference environment rather than automatically upgrading dependencies.

See:

- [`../versions.env`](../versions.env)
- [`../kubernetes/images.lock`](../kubernetes/images.lock)
- [`../docs/upgrade-validation.md`](../docs/upgrade-validation.md)

A fresh installation requires obtaining the external dependencies described in `docs/dependencies.md`. The reference environment has been validated on the original Mac; installation on an unrelated machine has not been independently validated.
