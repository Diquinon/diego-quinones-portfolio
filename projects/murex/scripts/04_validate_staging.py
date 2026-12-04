
from pathlib import Path
import duckdb

PROJECT_DIR = Path(__file__).resolve().parents[1]
DB_PATH = PROJECT_DIR / "database" / "murex_datamart.duckdb"

con = duckdb.connect(str(DB_PATH), read_only=True)

tables = [
    "raw_cashflows",
    "raw_counterparties",
    "raw_instruments",
    "raw_market_prices",
    "raw_trades"
]

print("\nMUREX DATAMART - STAGING VALIDATION")
print("=" * 45)

total = 0

for table in tables:
    count = con.execute(
        f"SELECT COUNT(*) FROM staging.{table}"
    ).fetchone()[0]

    total += count
    print(f"{table:<25} {count:>5} records")

print("-" * 45)
print(f"TOTAL STAGING RECORDS: {total}")

print("\nCORE TABLES")

core_tables = [
    "dim_counterparty",
    "dim_instrument",
    "fact_trade",
    "fact_market_price",
    "fact_cashflow"
]

for table in core_tables:
    count = con.execute(
        f"SELECT COUNT(*) FROM core.{table}"
    ).fetchone()[0]

    print(f"{table:<25} {count:>5} records")

con.close()
