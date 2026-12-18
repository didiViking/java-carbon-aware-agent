
import argparse
import json
import random
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--count", type=int, default=10000)
parser.add_argument("--seed", type=int, default=42)
args = parser.parse_args()

rng = random.Random(args.seed)

categories = [
    "electronics",
    "books",
    "clothing",
    "sports",
    "home",
    "food",
    "beauty",
    "office",
]

transactions = [
    {
        "category": rng.choice(categories),
        "amountCents": rng.randint(100, 100000),
    }
    for _ in range(args.count)
]

output = Path(__file__).resolve().parent / "data"
output.mkdir(exist_ok=True)

filename = output / (
    f"transactions-{args.count}-seed{args.seed}.json"
)

with filename.open("w") as file:
    json.dump(transactions, file, separators=(",", ":"))

print(f"Transactions: {args.count}")
print(f"Seed: {args.seed}")
print(f"File: {filename}")
print(f"Size: {filename.stat().st_size / 1024:.2f} KiB")

