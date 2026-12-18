
# Dependency Upgrade and Validation

## Purpose

This project maintains a reproducible reference environment for
Java application observability and AI-assisted sustainability analysis.

Dependency upgrades must not silently change the reference environment
or invalidate previously collected experimental results.

The validated versions are recorded in `versions.env`.

## Version management principles

1. Pin versions for all reference components.
2. Avoid floating tags such as `latest`.
3. Record container image digests.
4. Record checksums for downloaded binaries and Helm archives.
5. Preserve the original experimental results.
6. Upgrade one component at a time.
7. Validate telemetry compatibility before accepting an upgrade.
8. Re-run controlled experiments when application instrumentation
   or runtime components change.

## Upgrade categories

### Application and instrumentation

Includes:

- Java
- Spring Boot
- OpenTelemetry Java Agent
- RETIT extension

These components directly affect application execution,
instrumentation and resource measurements.

Any upgrade requires:

- Successful application build.
- Functional regression tests.
- Metric name and unit validation.
- Request CPU and allocation validation.
- Baseline versus optimized experiment comparison.

### Observability infrastructure

Includes:

- VictoriaMetrics
- VMAuth
- VictoriaLogs
- VictoriaTraces
- vmagent
- OpenTelemetry Collector

Any upgrade requires:

- Configuration validation.
- Successful startup.
- OTLP ingestion verification.
- MetricsQL query validation.
- Historical counter query validation.
- MCP connectivity validation.

### Kubernetes energy telemetry

Includes:

- Kepler Helm chart.
- Kepler container image.
- Kubernetes manifests.

Any upgrade requires:

- Helm installation validation.
- Successful pod startup.
- Scrape target validation.
- Metric name and label verification.
- Energy source verification.

Simulated energy metrics must never be treated as real hardware
measurements.

### AI integration

Includes:

- VictoriaMetrics MCP Server.
- VictoriaMetrics query skill.
- Carbon-aware Java skill.

Any upgrade requires:

- MCP connection validation.
- Metric discovery validation.
- Historical query validation.
- Controlled experiment reconstruction.
- Carbon calculation validation.
- SCI limitation reasoning.
- Dashboard generation validation.

## Upgrade procedure

### 1. Create an upgrade branch

```bash
git checkout -b upgrade/component-name
```

### 2. Change one dependency

Update the corresponding entry in `versions.env`
and the relevant deployment configuration.

Do not upgrade several unrelated components simultaneously.

### 3. Validate installation

Verify that the new component starts successfully
and that its health checks pass.

### 4. Validate telemetry

Compare metric names, labels, units and measurement semantics
against the existing reference environment.

### 5. Validate MCP

Execute the established read-only agent validation prompts.

### 6. Re-run experiments when necessary

For changes affecting Java execution or instrumentation:

- Generate the same dataset.
- Use the same seed.
- Preserve the functional workload.
- Run baseline and optimized implementations.
- Validate request accounting.
- Collect historical telemetry.
- Compare results with the reference methodology.

### 7. Document the result

Record:

- Previous version.
- New version.
- Reason for upgrading.
- Configuration changes.
- Validation results.
- Known compatibility issues.
- Changes to experimental results.

### 8. Publish the new reference

Only merge the upgrade after successful validation.

Preserve previous experimental result files and identify
the environment version used for each experiment.

## Reference environment

The original validated environment is documented in:

- `versions.env`
- `README.md`
- `mcp/README.md`
- `skills/README.md`

This reference should remain reproducible independently
of future dependency upgrades.

## External dependencies

The local VictoriaStack configuration currently depends
on a separate VictoriaStack checkout.

Its upstream commit and local adaptations must be documented.

Third-party binaries and container images remain subject
to their respective licenses and distribution requirements.
