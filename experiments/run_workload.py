
import argparse
import json
import math
import time
import statistics
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
TELEMETRY_WAIT = 5


def timestamp():
    return datetime.now(timezone.utc).isoformat()


def percentile(values, p):
    ordered = sorted(values)
    index = max(0, math.ceil(len(ordered) * p / 100) - 1)
    return ordered[index]


def send_request(url, payload, expected_count):
    request = urllib.request.Request(
        url,
        data=payload,
        headers={"Content-Type": "application/json"},
        method="POST",
    )

    start = time.perf_counter()

    with urllib.request.urlopen(request, timeout=30) as response:
        body = response.read()

    latency = (time.perf_counter() - start) * 1000

    report = json.loads(body)

    if report["transactionCount"] != expected_count:
        raise ValueError("Unexpected transaction count")

    return latency


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--mode",
        choices=["baseline", "optimized"],
        required=True,
    )
    parser.add_argument("--count", type=int, default=10000)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--warmup", type=int, default=30)
    parser.add_argument("--duration", type=int, default=60)
    parser.add_argument("--requests", type=int, default=0)

    args = parser.parse_args()

    if (
        args.count <= 0
        or args.warmup < 0
        or args.duration <= 0
        or args.requests < 0
    ):
        parser.error("Invalid workload parameters")

    dataset = (
        BASE_DIR / "data" /
        f"transactions-{args.count}-seed{args.seed}.json"
    )

    payload = dataset.read_bytes()

    url = f"http://localhost:8080/api/report/{args.mode}"

    print(f"Mode: {args.mode}")
    print(f"Dataset: {dataset.name}")
    print(f"Warm-up: {args.warmup}s")

    if args.requests:
        print(f"Fixed work: {args.requests} requests")
    else:
        print(f"Fixed duration: {args.duration}s")

    # Verify application connectivity
    try:
        with urllib.request.urlopen(
            "http://localhost:8080/health", timeout=5
        ) as response:
            print(f"Health check: HTTP {response.status}")
    except Exception as error:
        raise SystemExit(f"Application unavailable: {error}")

    # Warm-up
    warmup_requests = 0
    deadline = time.monotonic() + args.warmup

    while time.monotonic() < deadline:
        try:
            send_request(url, payload, args.count)
            warmup_requests += 1
        except Exception as error:
            raise SystemExit(f"Warm-up failed: {error}")

    print(f"Warm-up completed: {warmup_requests} requests")
    print(f"Waiting {TELEMETRY_WAIT}s for telemetry export")

    time.sleep(TELEMETRY_WAIT)

    # Measurement
    print("Measurement started")

    latencies = []
    errors = 0
    attempts = 0

    started_at = timestamp()
    start = time.monotonic()

    while True:
        if args.requests:
            if attempts >= args.requests:
                break
        elif time.monotonic() - start >= args.duration:
            break

        attempts += 1

        try:
            latency = send_request(url, payload, args.count)
            latencies.append(latency)

        except Exception as error:
            errors += 1
            print(f"Request failed: {error}")

            if errors >= 3:
                raise SystemExit(
                    "Experiment aborted: three request failures. "
                    "Results are invalid."
                )

            time.sleep(1)

    elapsed = time.monotonic() - start
    ended_at = timestamp()

    print("Measurement completed")
    print(f"Waiting {TELEMETRY_WAIT}s for final telemetry export")

    time.sleep(TELEMETRY_WAIT)

    telemetry_ready_at = timestamp()

    successful = len(latencies)
    transactions = successful * args.count

    result = {
        "mode": args.mode,
        "dataset": dataset.name,
        "dataset_seed": args.seed,
        "transactions_per_request": args.count,
        "workload_type": (
            "fixed_work" if args.requests else "fixed_duration"
        ),
        "concurrency": 1,
        "warmup_seconds": args.warmup,
        "warmup_requests": warmup_requests,
        "telemetry_wait_seconds": TELEMETRY_WAIT,
        "started_at": started_at,
        "ended_at": ended_at,
        "telemetry_ready_at": telemetry_ready_at,
        "duration_seconds": round(elapsed, 3),
        "attempted_requests": attempts,
        "successful_requests": successful,
        "failed_requests": errors,
        "transactions_processed": transactions,
        "requests_per_second": round(successful / elapsed, 3),
        "transactions_per_second": round(transactions / elapsed, 3),
        "experiment_valid": errors == 0,
    }

    if latencies:
        result.update({
            "mean_latency_ms": round(
                statistics.mean(latencies), 3
            ),
            "p50_latency_ms": round(
                percentile(latencies, 50), 3
            ),
            "p95_latency_ms": round(
                percentile(latencies, 95), 3
            ),
            "p99_latency_ms": round(
                percentile(latencies, 99), 3
            ),
        })

    output_dir = BASE_DIR / "results"
    output_dir.mkdir(exist_ok=True)

    filename = datetime.now(timezone.utc).strftime(
        "%Y%m%dT%H%M%S%fZ"
    )

    output = output_dir / (
        f"{args.mode}-{args.count}-{filename}.json"
    )

    output.write_text(json.dumps(result, indent=2) + "\n")

    print(json.dumps(result, indent=2))
    print(f"Results saved: {output}")


if __name__ == "__main__":
    main()

