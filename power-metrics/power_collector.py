
import subprocess
import re
import time
import urllib.request

VM_URL = (
    "http://127.0.0.1:8427"
    "/metrics/insert/api/v1/import/prometheus"
)

LABELS = 'source="powermetrics",scope="host",host="apple-m4"'

POWER_FIELDS = {
    "CPU Power": "macos_cpu_power_watts",
    "GPU Power": "macos_gpu_power_watts",
    "ANE Power": "macos_ane_power_watts",
    "Combined Power (CPU + GPU + ANE)": "macos_combined_power_watts",
}

energy_joules = 0.0
interval = None
sample = {}


def send_metrics(metrics):
    timestamp = int(time.time() * 1000)

    payload = "\n".join(
        f"{name}{{{LABELS}}} {value} {timestamp}"
        for name, value in metrics.items()
    ) + "\n"

    request = urllib.request.Request(
        VM_URL,
        data=payload.encode(),
        method="POST",
        headers={"Content-Type": "text/plain"},
    )

    with urllib.request.urlopen(request, timeout=5) as response:
        print(f"Sent {len(metrics)} metrics: HTTP {response.status}")


process = subprocess.Popen(
    [
        "powermetrics",
        "--samplers", "cpu_power",
        "-i", "1000",
        "-b", "0",
    ],
    stdout=subprocess.PIPE,
    text=True,
    bufsize=1,
)

try:
    for line in process.stdout:
        line = line.strip()

        match = re.search(r"\(([\d.]+)ms elapsed\)", line)

        if match:
            interval = float(match.group(1)) / 1000
            sample = {}

        for field, metric in POWER_FIELDS.items():
            match = re.fullmatch(
                re.escape(field) + r":\s*([\d.]+)\s*mW",
                line,
            )

            if match:
                sample[metric] = float(match.group(1)) / 1000

        if (
            "macos_combined_power_watts" in sample
            and "macos_cpu_power_watts" in sample
            and interval is not None
        ):
            cpu_watts = sample["macos_cpu_power_watts"]
            energy_joules += cpu_watts * interval

            sample["macos_cpu_energy_joules_total"] = energy_joules

            try:
                send_metrics(sample)
            except Exception as error:
                print(f"Ingestion failed: {error}")

            print(
                f"CPU: {cpu_watts:.3f} W | "
                f"CPU energy: {energy_joules:.3f} J"
            )

            sample = {}
            interval = None

except KeyboardInterrupt:
    print("\nStopping power collector")

finally:
    process.terminate()
    process.wait()

