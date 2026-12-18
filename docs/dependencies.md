
# External Dependencies and Reproducibility

This document describes the dependencies that are not distributed
directly in this repository and how to obtain the validated reference
versions.

## 1. Java instrumentation agents

The Java application requires two external JAR files.

| Component | Version | SHA256 |
|---|---|---|
| OpenTelemetry Java Agent | 2.34.0 | `da44154cea128257779c8a782b9651fd7c0c6aa177cd3810f9a867ac8509555d` |
| RETIT Java Agent Extension | 0.1.5-beta | `78955d0548c2dda386bbcfa889ef10a350fa734f6801f5ebe9af1dc19fa93e77` |

The JAR files are intentionally excluded from Git because of their
size and distribution considerations.

### OpenTelemetry Java Agent

Upstream project:

https://github.com/open-telemetry/opentelemetry-java-instrumentation

Release:

https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/tag/v2.34.0

Download the Java agent from the official release assets.

### RETIT extension

Upstream project:

https://github.com/RETIT/opentelemetry-javaagent-extension

Reference version: `0.1.5-beta`.

Obtain the extension JAR from the corresponding upstream release
or build it from the tagged source.

Verify both files before building the application.

Expected directory:

```text
java-app/agents/
├── opentelemetry-javaagent.jar
└── retit-extension.jar
```

Verification:

```bash
cd java-app/agents

shasum -a 256 opentelemetry-javaagent.jar
shasum -a 256 retit-extension.jar
```

Compare the results with the checksums above.

Do not silently replace either artifact with a newer version.

## 2. VictoriaStack

The reference environment uses:

Repository:

https://github.com/VictoriaMetrics/VictoriaStack

Validated upstream commit:

`7e42e8123126c589847498dbb4e7af944b6fabec`

Clone the reference revision:

```bash
git clone https://github.com/VictoriaMetrics/VictoriaStack.git

cd VictoriaStack

git checkout 7e42e8123126c589847498dbb4e7af944b6fabec
```

The local demo expects the deployment directory to contain:

- `otel-single-node-local.yml`
- `config/otelcollector/config-local.yml`
- `config/vmauth/single-node.yml`

Set the environment variable if the checkout is elsewhere:

```bash
export VICTORIASTACK_DIR="$HOME/VictoriaStack/deployment"
```

The locally adapted configuration files are not included in this
repository pending clarification of upstream licensing.

Review the upstream license and configuration requirements before
redistributing adapted files.

## 3. Kepler Helm chart

The repository includes the official Kepler Helm chart:

`kubernetes/charts/kepler-helm-0.14.3.tgz`

Reference:
- Chart version: 0.14.3
- Application version: v0.14.3
- Upstream release: https://github.com/sustainable-computing-io/kepler/releases/tag/v0.14.3

SHA256:

`be799b422e81a500bdaacfccafdbc4d7be40cc4af8fcd0e32b0fa76bb0486bdb`

Verify:

```bash
shasum -a 256 kubernetes/charts/kepler-helm-0.14.3.tgz
```

## 4. Container images

The validated image references and digests are maintained in:

`kubernetes/images.lock`

The locally built Java application image has a machine-specific
image ID. It must be rebuilt on a new machine.

The container image digests describe the inspected local reference
images and should be revalidated when changing the platform or
pulling new images.

## 5. Reproducibility boundaries

The repository provides a pinned reference configuration and
experiment methodology.

A fresh installation still requires:

1. Obtaining the external Java instrumentation JARs.
2. Checking out the documented VictoriaStack revision.
3. Applying the required local VictoriaStack configuration.
4. Building the Java application image.
5. Making the required container images available to OrbStack.

The local reference environment is validated on Apple Silicon
with OrbStack and Kubernetes.

This does not imply that the entire environment can be installed
offline on an arbitrary machine.

## 6. Updating dependencies

Follow:

`docs/upgrade-validation.md`

Changes to instrumentation, application runtime or telemetry
components must be validated before replacing the reference versions.

Preserve previous experiment results and document the environment
used to generate each new comparison.
