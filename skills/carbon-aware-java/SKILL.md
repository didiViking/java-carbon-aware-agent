---
name: carbon-aware-java
description: Analyze Java resource efficiency, energy telemetry, operational carbon scenarios and Software Carbon Intensity (SCI) using the local Java carbon-aware lab. Use for baseline versus optimized workload comparisons, RETIT and OpenTelemetry interpretation, Kepler energy provenance, macOS power measurements, carbon intensity, emissions per request, and sustainability questions requiring evidence from VictoriaMetrics.
---

# Carbon-aware Java analysis

## Access and scope

Use the victoriametrics-query skill for query guidance when available. Execute queries through the victoriametrics-local MCP server, not curl, Bash or external services. Use only read-only metric discovery, metadata, series and query operations. Do not change configuration, ingest or delete data, export bulk data or access credentials. If MCP is unavailable, report the blocker. These instructions are not an enforced security boundary.

## Metric semantics

Discover actual metric names and labels before querying. Preserve dotted OpenTelemetry names and labels. Scope application queries to service.name=carbon-aware-java and deployment.environment.name=kubernetes; discover the relevant pod and http.route. Exclude local and docker-test instances unless requested.

| Metric | Meaning and unit |
|---|---|
| http.server.request.duration_count | Cumulative HTTP request count by route |
| io.retit.resource.demand.cpu.ms | Cumulative instrumented request-thread CPU time, milliseconds; not all asynchronous work |
| io.retit.resource.demand.memory.bytes | Cumulative allocated heap bytes, not retained memory |
| io.retit.emissions.java.process.cpu.time | Cumulative JVM process CPU time, milliseconds; preferred for lab experiment comparisons |
| jvm.cpu.time | JVM CPU time, seconds; do not silently substitute for RETIT process CPU |
| jvm.cpu.recent_utilization | CPU utilization ratio; multiply by 100 for percent |
| macos_cpu_power_watts | Host CPU power reading, watts |
| macos_cpu_energy_joules_total | Derived cumulative host CPU energy, joules; Python collector integrates powermetrics readings using actual sample intervals; resets on restart |
| carbon_intensity_gco2e_per_kwh | Carbon intensity gauge, gCO2e/kWh; source=synthetic denotes hypothetical scenarios |
| kepler_*_joules_total, kepler_*_watts | Kubernetes energy and power; energy_source=fake denotes simulation, not physical measurement |

RETIT request counters cover qualifying top-level spans with matching start/end threads; CPU is truncated to integer milliseconds per request. Do not sum request CPU and JVM process CPU as independent consumption. Do not infer units from decimal precision. Verify unfamiliar metrics using metadata or authoritative definitions; report uncertainty when unavailable.

## Compare controlled experiments

1. Identify baseline and optimized run windows, routes, workload size, successful request counts and concurrency. Ask for missing start, end and telemetry-ready timestamps when formal comparison requires them. Never invent run boundaries. For exploratory questions, label aggregate or recent-rate results as exploratory, not controlled experiments.
2. Discover matching series and retain full label sets. For each request counter, query last_over_time(selector[5s]) at start and telemetry-ready timestamps. For RETIT JVM process CPU and host energy, query at start and end. Use historical instant queries, preferably with cache disabled if supported. Example selector: `{__name__="io.retit.resource.demand.cpu.ms", "service.name"="carbon-aware-java", "deployment.environment.name"="kubernetes", "http.route"="/api/report/baseline"}`. Optimized route is /api/report/optimized. Discover actual label syntax supported by the server.
3. Match identical series before subtracting snapshots. Reject missing, nonfinite, changed-series or negative deltas; inspect counter resets within the window when possible. Endpoint checks alone cannot exclude resets. Never replace missing samples with zero. Report snapshot age and export timing limitations. For host energy filter source=powermetrics, scope=host, host=apple-m4 after verifying labels.
4. Sum valid per-series deltas only after validation. Verify HTTP count against the expected successful workload count; HTTP counters may include failed requests, so check status labels or independent workload results when available. If counts disagree, do not report formal normalized results as validated. Normalize request CPU by request count; normalize allocation by request count and 1048576 for MiB/request. Divide RETIT process CPU milliseconds by 1000 for seconds.
5. For measured mean power use avg_over_time of the power gauge over the measurement window. Energy divided by elapsed seconds is a separate derived average; label it accordingly. Do not assume the two are identical.
6. Compare like-for-like runs. For repeated runs compute per-run values first, then medians by implementation. Percent change = (optimized - baseline) / baseline * 100; if baseline is zero, report undefined. Do not mix exploratory aggregates with formal results. Note instrumentation differences, background load and sampling limitations.

## Carbon estimation and SCI

Retrieve carbon intensity scenarios using their actual labels and a historical gauge lookback appropriate to the publishing interval (15 seconds in this lab; up to 5 minutes with freshness caveat). Never treat synthetic scenarios as actual grid intensity. For constant intensity:

- E_kWh = E_J / 3600000
- O_gCO2e = E_kWh * I_gCO2e_per_kWh
- O_mgCO2e = E_J * I_gCO2e_per_kWh / 3600
- O_per_request = O / validated request count

For varying intensity, integrate matched energy increments and intensity over time rather than multiplying unrelated averages. Do not use fake Kepler energy in physical emissions estimates. Do not add overlapping host, node, pod, process or combined CPU/GPU/ANE energy estimates. Host CPU energy is not total device energy or application energy. Host energy divided by requests is a host-window normalization, not app emissions per request. CPU-time allocation alone is not validated energy attribution; require a defensible allocation model and appropriate denominator before using it.

SCI = (O + M) / R, where O = E * I, M is allocated embodied emissions, and R is the functional unit. Requests can be R for equivalent work. Full application SCI requires a defined software boundary, defensible energy measurement or estimation/allocation, appropriate carbon intensity and embodied emissions allocation. If any are missing, report the gap; never substitute zero for missing M or claim a full SCI score. Label scenario estimates as hypothetical operational emissions for the host CPU boundary.

## Response requirements

Provide a concise conclusion and a comparison table with units, run windows, request counts and percent changes where relevant. Include actual queries and evaluation timestamps or a compact evidence section. Distinguish measured resource counters, sampled power, derived energy, simulated Kepler data, synthetic intensity and calculated emissions. Separate observations from possible explanations; do not claim unmeasured JVM overhead, causal energy savings or production recommendations from this lab alone. State missing data, uncertainty and retention limitations (configured seven days). If historical data has expired, ask for archived experiment results and clearly label their provenance rather than pretending to query live data. Confirm skills and tools actually used; do not claim a tool ran without evidence.
