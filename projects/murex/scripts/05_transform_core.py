
import duckdb
from pathlib import Path

# ==========================================
# MUREX DATAMART - STAGING INSPECTION
# ==========================================

DB_PATH = (
    Path(__file__).resolve().parents[1]
    / "database"
    / "murex_datamart.duckdb"
)

con = duckdb.connect(str(DB_PATH), read_only=True)

try:
    print("=" * 55)
    print("MUREX DATAMART - STAGING STRUCTURE")
    print("=" * 55)

    tables = con.execute("""
        SELECT table_name
        FROM information_schema.tables
        WHERE table_schema = 'staging'
        ORDER BY table_name
    """).fetchall()

    for (table_name,) in tables:

        print(f"\nTABLE: staging.{table_name}")
        print("-" * 45)

        columns = con.execute(
            f"DESCRIBE staging.{table_name}"
        ).fetchall()

        for column in columns:
            print(f"{column[0]:25} {column[1]}")

        count = con.execute(
            f"SELECT COUNT(*) FROM staging.{table_name}"
        ).fetchone()[0]

        print(f"TOTAL RECORDS: {count}")

    print("\nInspection completed successfully.")

finally:
    con.close()
