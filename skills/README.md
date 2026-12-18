
# Agent skills

This project combines existing VictoriaMetrics query capabilities with
domain-specific sustainability knowledge to enable AI-assisted analysis
of Java application resource consumption, energy and carbon emissions.

## Skills

| Skill | Responsibility |
| --- | --- |
| `victoriametrics-query` | Metric discovery, MetricsQL queries and observability analysis |
| `carbon-aware-java` | Resource efficiency, energy measurement, carbon estimation and SCI interpretation |

The VictoriaMetrics skill is maintained upstream:

https://github.com/VictoriaMetrics/skills

The carbon-aware Java skill is maintained in this repository.

## Architecture

```mermaid
flowchart TD
    A[Developer question] --> B[Claude Desktop]
    B --> C[VictoriaMetrics query skill]
    B --> D[Carbon-aware Java skill]
    C --> E[VictoriaMetrics MCP server]
    D --> E
    E --> F[VictoriaMetrics]
```

The skills provide complementary knowledge. The MCP server provides
access to the telemetry.

The upstream VictoriaMetrics query skill uses curl in its examples.
For this project, query execution is performed through MCP instead.

## Prerequisites

- Running observability infrastructure.
- Java application telemetry available in VictoriaMetrics.
- VictoriaMetrics MCP server configured in Claude Desktop.
- Claude Desktop with custom skill support.

See [MCP integration](../mcp/README.md) for connection instructions.

## Install the VictoriaMetrics query skill

Clone the upstream repository:

```bash
git clone https://github.com/VictoriaMetrics/skills.git vm-skills

cd vm-skills/plugins/query/skills

zip -r ~/victoriametrics-query.zip victoriametrics-query
```

Upload `victoriametrics-query.zip` through the Claude Desktop
skill upload interface.

## Install the carbon-aware Java skill

From the root of this repository:

```bash
cd skills

zip -r carbon-aware-java.zip carbon-aware-java

unzip -l carbon-aware-java.zip
```

Upload `carbon-aware-java.zip` into Claude Desktop.

Enable both skills.

The `agents/openai.yaml` file provides additional agent metadata
for portability and is not required by Claude Desktop.

## Carbon-aware Java skill

The custom skill provides guidance on:

- OpenTelemetry and RETIT metric semantics.
- Application CPU consumption and heap allocation.
- Counter validation and historical measurement windows.
- Controlled workload comparisons.
- Host CPU power and derived energy measurements.
- Simulated Kepler energy metrics.
- Synthetic carbon intensity scenarios.
- Operational carbon calculations and unit conversions.
- Software Carbon Intensity (SCI) methodology.
- Measurement boundaries and energy attribution.
- Evidence-based conclusions and uncertainty.

The skill does not contain experimental results. The agent must
retrieve telemetry and calculate its findings independently.

## Validation

### Explicit skill selection

Start a new conversation and ask:

> Use the victoriametrics-query and carbon-aware-java skills with
> the victoriametrics-local MCP server.
>
> Is my optimized Java implementation more resource-efficient,
> and does it have a lower carbon footprint than the baseline?
>
> Use actual telemetry as evidence. Confirm which skills and
> MCP tools you used.

Both skills were successfully loaded, and telemetry queries were
executed through MCP rather than curl.

### Automatic skill selection

Start a new conversation without naming the skills or tools:

> I've optimized my Java application to reduce unnecessary
> processing and memory allocation.
>
> Can you investigate whether my changes actually made the
> application more sustainable, using the available
> observability data?

The agent automatically selected the carbon-aware Java skill,
discovered relevant metrics and queried VictoriaMetrics.

Automatic selection of both skills was not demonstrated.
Explicit selection of both skills was successfully validated.

### Carbon reasoning

Continue the conversation:

> Calculate the hypothetical operational carbon emissions per
> request under each available carbon intensity scenario.
>
> Explain whether these estimates represent an application
> carbon footprint or a valid SCI score.
>
> Distinguish measured, derived, simulated and synthetic data.

The agent successfully calculated hypothetical operational
emissions and identified the limitations of application-level
energy attribution and SCI calculation.

### Dashboard generation

Ask the agent:

> Present your findings in a visual dashboard, including
> resource consumption, energy measurements, hypothetical
> carbon emissions and measurement limitations.

The agent generated a dashboard containing:

- Baseline and optimized resource comparisons.
- Per-pod CPU and heap allocation measurements.
- JVM process CPU consumption.
- Host CPU power and energy.
- Idle power reference measurements.
- Synthetic carbon intensity scenarios.
- Measurement limitations.

Dashboard generation does not require an additional
visualization backend.

## Validation findings

The agent independently demonstrated the ability to:

- Discover metrics and their labels.
- Separate Kubernetes, Docker and local JVM instances.
- Compare resource consumption per request.
- Detect counter resets and telemetry gaps.
- Distinguish allocated memory from retained memory.
- Exclude simulated Kepler energy from measured estimates.
- Calculate hypothetical operational emissions.
- Identify missing information required for a full SCI score.
- Generate visual summaries from retrieved telemetry.

## Known limitations

Without exact experiment timestamps, the agent inferred workload
windows from request counters. These windows included warm-up
traffic and idle periods.

Consequently, independently generated comparisons are exploratory
and should not replace the controlled experiment results.

Host CPU energy is derived from sampled macOS power measurements.
It cannot be directly attributed to the Java application.

Kepler energy and power measurements produced by the fake meter
are simulated. Carbon intensity values are synthetic scenarios.

Hypothetical operational emissions are valid within their stated
measurement boundary and assumptions. They do not establish an
actual application carbon footprint.

A full SCI calculation requires a defined software boundary,
a defensible energy attribution methodology, appropriate carbon
intensity data, embodied emissions and a functional unit.

Historical telemetry is subject to the configured seven-day
retention period. Archived experiment results remain available
in the repository.

## Safety and reproducibility

Use MCP query tools for telemetry retrieval. Do not modify
application deployments, infrastructure or stored telemetry
during analysis.

Skill instructions guide agent behavior but do not constitute
a security boundary. Production deployments should enforce
read-only access through appropriate authorization controls.

The telemetry backend and MCP server run locally. Claude Desktop
uses a hosted AI model, so this workflow is not entirely offline.

## References

- [VictoriaMetrics skills](https://github.com/VictoriaMetrics/skills)
- [VictoriaMetrics MCP server](https://github.com/VictoriaMetrics/mcp-victoriametrics)
- [OpenTelemetry](https://opentelemetry.io/)
- [Kepler](https://github.com/sustainable-computing-io/kepler)
- [RETIT OpenTelemetry Java agent extension](https://github.com/RETIT/opentelemetry-javaagent-extension)
- [Software Carbon Intensity specification](https://sci.greensoftware.foundation/)

