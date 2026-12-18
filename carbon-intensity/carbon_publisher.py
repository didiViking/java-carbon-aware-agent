
import csv
import time
import urllib.request
import urllib.error
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
DATA_FILE = BASE_DIR / "data" / "carbon_scenarios.csv"

VM_URL = (
    "http://127.0.0.1:8427"
    "/metrics/insert/api/v1/import/prometheus"
)

PUBLISH_INTERVAL = 15


def load_scenarios():
    with DATA_FILE.open(newline="") as file:
        return list(csv.DictReader(file))


def publish_metrics(scenarios):
    timestamp = int(time.time() * 1000)
    metrics = []

    for row in scenarios:
        scenario = row["scenario"]
        intensity = float(
            row["carbon_intensity_gco2e_per_kwh"]
        )
        source = row["source"]

        metric = (
            'carbon_intensity_gco2e_per_kwh'
            f'{{scenario="{scenario}",source="{source}"}}'
            f' {intensity} {timestamp}'
        )

        metrics.append(metric)

    payload = "\n".join(metrics) + "\n"

    request = urllib.request.Request(
        VM_URL,
        data=payload.encode("utf-8"),
        headers={"Content-Type": "text/plain"},
        method="POST",
    )

    with urllib.request.urlopen(request, timeout=10) as response:
        print(
            f"HTTP {response.status} | "
            f"Published {len(metrics)} carbon intensity scenarios"
        )


def main():
    scenarios = load_scenarios()

    print("Carbon intensity publisher started")
    print(f"Dataset: {DATA_FILE}")
    print(f"Publishing every {PUBLISH_INTERVAL} seconds")

    for row in scenarios:
        print(
            f'{row["scenario"]}: '
            f'{row["carbon_intensity_gco2e_per_kwh"]} '
            "gCO2e/kWh"
        )

    try:
        while True:
            try:
                publish_metrics(scenarios)
            except (urllib.error.URLError, TimeoutError) as error:
                print(f"Publishing failed: {error}")

            time.sleep(PUBLISH_INTERVAL)

    except KeyboardInterrupt:
        print("\nCarbon intensity publisher stopped")


if __name__ == "__main__":
    main()

