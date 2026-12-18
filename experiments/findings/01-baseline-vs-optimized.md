
# Java resource efficiency and carbon awareness

## Objective

Investigate whether application-level resource optimizations
can be observed across application telemetry, JVM resource
consumption, host CPU energy and estimated carbon emissions.

These experiments provide comparative telemetry for the
carbon-aware AI agent, rather than a comprehensive Java
performance benchmark.

## Experimental setup

- Apple M4, 24 GB RAM
- OrbStack Kubernetes
- Java 17 and Spring Boot
- OpenTelemetry Java Agent 2.34.0
- RETIT OpenTelemetry Java Agent extension
- VictoriaStack
- macOS powermetrics
- Synthetic carbon intensity scenarios

The baseline implementation parses the input JSON three
times, while the optimized implementation parses it once
and combines the aggregation operations.

Both implementations produce equivalent reports.

## Workload

- Dataset: 10,000 input transactions, seed 42
- 1,000 HTTP requests per experiment
- 10 million input transactions per experiment
- 30-second warm-up
- Sequential requests, concurrency 1
- Three experiments per implementation
- Six experiments and zero failed requests
- OpenTelemetry metric export interval: 1 second

Request counters were validated against the workload runner
using cumulative counter snapshots before measurement and
after the final telemetry export.

## Results

Median values across three experiments per implementation.

| Metric | Baseline | Optimized | Change |
|---|---:|---:|---:|
| Execution time (s) | 12.710 | 10.817 | -14.9% |
| Requests/sec | 78.676 | 92.450 | +17.5% |
| Mean latency (ms) | 12.644 | 10.748 | -15.0% |
| P50 latency (ms) | 7.572 | 6.305 | -16.7% |
| P95 latency (ms) | 48.064 | 46.337 | -3.6% |
| RETIT CPU/request (ms) | 3.093 | 1.428 | -53.8% |
| Heap allocation/request (MiB) | 11.373 | 4.921 | -56.7% |
| JVM process CPU time (s) | 4.310 | 2.350 | -45.5% |
| Host CPU energy (J) | 118.870 | 80.822 | -32.0% |

The individual experiment results are available in
[results](../results/baseline-vs-optimized/).

## Carbon intensity scenarios

Estimated operational host CPU emissions are calculated as:

    Carbon emissions (gCO2e) =
        Energy (kWh) * Carbon intensity (gCO2e/kWh)

Using the median host CPU energy measurements:

| Carbon intensity (gCO2e/kWh) | Baseline (mgCO2e) | Optimized (mgCO2e) |
|---:|---:|---:|
| 50 | 1.651 | 1.123 |
| 250 | 8.255 | 5.613 |
| 500 | 16.510 | 11.225 |
| 800 | 26.416 | 17.960 |

At identical carbon intensity, the estimated host CPU
emissions decrease by approximately 32%.

## Findings

- Application-level optimization is visible in both
  performance and resource consumption telemetry.
- RETIT provides request-level CPU and heap allocation
  information beyond conventional JVM metrics.
- Lower application resource demand coincided with lower
  host CPU energy consumption in these experiments.
- Carbon intensity provides additional context for
  interpreting energy consumption.
- Performance improvements and energy reductions are
  not necessarily proportional.

## Limitations

- These are preliminary experiments on a single laptop.
- Host CPU energy includes other processes and cannot
  be attributed exclusively to the Java application.
- Energy measurement boundaries are approximate.
- RETIT request CPU measurements cover the instrumented
  request thread, not all JVM activity.
- Heap allocation is not retained heap memory.
- Kepler uses a simulated power meter in this environment.
  Its energy metrics are excluded from carbon calculations.
- Carbon intensity scenarios are synthetic.
- Instrumentation overhead has not been isolated.
- These estimates do not represent the application's
  complete carbon footprint or a full SCI score.

## Next steps

Expose the collected telemetry to an AI agent through MCP
and develop a carbon-aware skill that enables the agent
to interpret performance, resource consumption, energy
and carbon intensity while respecting measurement
boundaries and uncertainty.

