
#!/usr/bin/env bash

set -euo pipefail

DEMO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNS_DIR="$DEMO_DIR/runtime/runs"

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 <RUN_ID>"
    echo
    echo "Available runs:"

    if [[ -d "$RUNS_DIR" ]]; then
        ls -1 "$RUNS_DIR"
    fi

    exit 1
fi

RUN_ID="$1"
RUN_DIR="$RUNS_DIR/$RUN_ID"

if [[ ! -f "$RUN_DIR/baseline.enriched.json" ||
      ! -f "$RUN_DIR/optimized.enriched.json" ]]; then

    echo "[FAIL] Completed experiment pair not found"
    exit 1
fi

python3 - "$RUN_DIR" <<'PY'
import json
import sys

from pathlib import Path

directory = Path(sys.argv[1])

baseline = json.loads(
    (directory / "baseline.enriched.json").read_text()
)

optimized = json.loads(
    (directory / "optimized.enriched.json").read_text()
)

for result in (baseline, optimized):
    if not result["experiment_valid"]:
        sys.exit("Invalid experiment")

    if not result["telemetry"]["request_count_match"]:
        sys.exit("Request accounting mismatch")

windows = []

for result in (baseline, optimized):
    windows.append(
        f'{result["mode"].upper()}\n'
        f'Route: /api/report/{result["mode"]}\n'
        f'Start: {result["started_at"]}\n'
        f'End: {result["ended_at"]}\n'
        f'Telemetry ready: {result["telemetry_ready_at"]}\n'
        f'Expected requests: {result["successful_requests"]}\n'
        f'Transactions per request: '
        f'{result["transactions_per_request"]}'
    )

window_text = "\n\n".join(windows)

prompt1 = f"""Use the victoriametrics-query and carbon-aware-java
skills with the victoriametrics-local MCP server.

I have just executed two implementations of the same Java
application, processing identical workloads.

Can you investigate whether the optimized implementation
is more resource-efficient?

Use these exact measurement windows (UTC):

{window_text}

Retrieve the telemetry independently through MCP.

Scope the Java metrics to the Kubernetes deployment
of carbon-aware-java.

Validate request accounting and exclude warm-up traffic.

Compare request-scoped CPU consumption, heap allocation,
JVM process CPU, throughput and request latency.

Investigate any conflicting performance indicators.
Distinguish observations from possible explanations.

Use historical counter snapshots where appropriate.
For request counters, include the final telemetry export.
For JVM process CPU and host energy, use the actual
measurement window.

Show the queries, units, evidence and limitations.
Confirm which skills and MCP tools you used.
"""

prompt2 = """Based on these same measurement windows,
does the optimized Java implementation have a lower
carbon footprint?

Retrieve host CPU energy and all available carbon
intensity scenarios through MCP.

Calculate hypothetical operational carbon emissions
per request under each scenario.

Distinguish application resource consumption,
host CPU energy estimates, simulated Kepler energy
and synthetic carbon intensity.

Can these estimates be considered an application
carbon footprint or a valid SCI score?

Explain what additional measurements or methodology
would be required.

Do not combine overlapping energy estimates.
"""

prompt3 = """Create a concise visual dashboard comparing
the baseline and optimized Java implementations using
the telemetry retrieved in this investigation.

Include:

- Request CPU consumption
- Heap allocation per request
- JVM process CPU consumption
- Throughput and latency
- Host CPU energy
- Hypothetical carbon emissions per request across
  all four carbon intensity scenarios

Show absolute values, units and percentage changes.

Highlight conflicting performance indicators as well
as improvements.

Clearly distinguish measured, derived, simulated
and synthetic data.

Do not present host CPU energy as application energy
or hypothetical emissions as an actual carbon footprint.
"""

prompts = [
    ("01-resource-efficiency.txt", prompt1),
    ("02-carbon-investigation.txt", prompt2),
    ("03-dashboard.txt", prompt3),
]

for filename, content in prompts:
    output = directory / filename
    output.write_text(content + "\n")
    print(f"[OK] Generated {output}")

markdown = directory / "prompts.md"

markdown.write_text(
    "# Java Carbon-Aware Agent - Live Demo\n\n"
    "## Prompt 1 - Resource efficiency\n\n"
    + prompt1
    + "\n## Prompt 2 - Carbon investigation\n\n"
    + prompt2
    + "\n## Prompt 3 - Dashboard\n\n"
    + prompt3
)

print(f"[OK] Generated {markdown}")
PY

echo
echo "Copy the first prompt to the clipboard:"
echo "pbcopy < \"$RUN_DIR/01-resource-efficiency.txt\""
