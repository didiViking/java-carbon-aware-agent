# Phase 5 — AI Agent Integration via MCP

## Components

- VictoriaMetrics MCP Server v1.23.0 (Darwin ARM64)
- Claude Desktop
- Local VictoriaMetrics v1.158.0
- MCP transport: stdio

## Architecture

Claude Desktop → VictoriaMetrics MCP Server → Local VictoriaMetrics

The MCP server connects to the existing VictoriaMetrics instance at `http://127.0.0.1:8428`.

No additional telemetry backend or locally hosted language model is required.

## Installation

Download the appropriate binary from:

https://github.com/VictoriaMetrics/mcp-victoriametrics/releases/tag/v1.23.0

Configure Claude Desktop with the local binary path and the following environment variables:

| Variable | Value |
|---|---|
| VM_INSTANCE_ENTRYPOINT | http://127.0.0.1:8428 |
| VM_INSTANCE_TYPE | single |
| MCP_SERVER_MODE | stdio |
| MCP_LOG_LEVEL | info |
| MCP_DISABLED_TOOLS | export,flags,metric_relabel_debug,downsampling_filters_debug,retention_filters_debug,test_rules,documentation |

Disabling these tools reduces the exposed functionality but does not constitute a strict read-only security boundary.

## Validation results

The agent successfully:

- Executed MetricsQL queries.
- Independently discovered 90 metric names.
- Identified all five relevant telemetry categories.
- Retrieved historical telemetry using experiment timestamps.
- Reconstructed baseline and optimized workload measurements.
- Calculated operational carbon estimates under four synthetic carbon intensity scenarios.
- Identified the limitations preventing a complete application-level SCI calculation.

## Historical experiment validation

| Metric | Baseline | Optimized |
|---|---:|---:|
| Requests | 1,000 | 1,000 |
| RETIT CPU time per request | 3.337 ms | 1.024 ms |
| Heap allocation per request | 11.374 MiB | 4.921 MiB |
| Host CPU energy | 122.772 J | 87.955 J |

## Carbon estimation

Estimated host CPU operational emissions:

| Carbon intensity (gCO2e/kWh) | Baseline (mgCO2e) | Optimized (mgCO2e) |
|---:|---:|---:|
| 50 | 1.705 | 1.222 |
| 250 | 8.526 | 6.108 |
| 500 | 17.052 | 12.216 |
| 800 | 27.283 | 19.546 |

These results represent the first experimental pair, not the median across all six experiments.

## Findings and limitations

MCP provides telemetry access, but does not guarantee correct domain-specific interpretation.

The validation identified several areas requiring additional agent guidance:

- Metric semantics and authoritative units.
- Counter snapshot selection and reset detection.
- Consistent unit conversions.
- Measurement boundaries and energy attribution.
- Distinguishing measured, derived, simulated and synthetic data.
- Operational carbon estimation versus full SCI calculation.

Host CPU energy is derived from macOS powermetrics readings. Kepler energy metrics are simulated, and carbon intensity values are synthetic.

The agent must not present these estimates as the actual carbon footprint of the Java application.

The telemetry backend and MCP server run locally, while Claude uses a remotely hosted language model. This is not a fully offline architecture.

## Next phase

Integrate existing VictoriaMetrics skills and develop complementary sustainability-specific guidance for reliable carbon-aware telemetry interpretation.
