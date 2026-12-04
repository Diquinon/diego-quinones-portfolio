
from pathlib import Path
from datetime import datetime
from uuid import uuid4
import csv
import duckdb

# =====================================================
# MUREX DATAMART - ETL 03
# Extract & Load - STAGING
# Database: DuckDB
# =====================================================

PROJECT_DIR = Path(__file__).resolve().parents[1]
DATA_DIR = PROJECT_DIR / "data"
DB_PATH = PROJECT_DIR / "database" / "murex_datamart.duckdb"

# Configuracion de las cinco fuentes
SOURCES = {
    "cashflows.csv": {
        "table": "raw_cashflows",
        "columns": [
            "cashflow_id", "trade_id", "due_date",
            "currency", "expected_amount",
            "settled_amount", "settlement_status"
        ]
    },
    "counterparties.csv": {
        "table": "raw_counterparties",
        "columns": [
            "counterparty_id", "counterparty_name",
            "counterparty_type", "country_code"
        ]
    },
    "instruments.csv": {
        "table": "raw_instruments",
        "columns": [
            "instrument_id", "product_type",
            "instrument_name", "base_currency",
            "quote_currency", "maturity_date"
        ]
    },
    "market_prices.csv": {
        "table": "raw_market_prices",
        "columns": [
            "price_date", "instrument_id",
            "price_factor", "price_source"
        ]
    },
    "trades.csv": {
        "table": "raw_trades",
        "columns": [
            "trade_id", "source_trade_ref",
            "trade_date", "value_date",
            "book_code", "counterparty_id",
            "instrument_id", "buy_sell",
            "notional", "currency", "trade_status"
        ]
    }
}


def validate_source(file_path, expected_columns):

    if not file_path.exists():
        raise FileNotFoundError(
            f"Source file not found: {file_path}"
        )

    with file_path.open(
        "r", encoding="utf-8-sig", newline=""
    ) as file:
        reader = csv.reader(file)
        actual_columns = next(reader, [])

    if actual_columns != expected_columns:
        raise ValueError(
            f"Invalid structure in {file_path.name}\n"
            f"Expected: {expected_columns}\n"
            f"Received: {actual_columns}"
        )


def main():

    if not DB_PATH.exists():
        raise FileNotFoundError(
            f"Database not found: {DB_PATH}"
        )

    batch_id = str(uuid4())
    con = duckdb.connect(str(DB_PATH))

    print("=" * 55)
    print("MUREX DATAMART - ETL STAGING")
    print("=" * 55)
    print(f"Batch ID: {batch_id}")

    try:

        # Crear tabla de auditoria
        con.execute("""
            CREATE TABLE IF NOT EXISTS
            staging.etl_load_audit (
                batch_id VARCHAR,
                source_file VARCHAR,
                target_table VARCHAR,
                rows_loaded BIGINT,
                load_status VARCHAR,
                loaded_at TIMESTAMP
            )
        """)

        con.execute("BEGIN TRANSACTION")

        total_rows = 0

        for filename, config in SOURCES.items():

            source_path = DATA_DIR / filename
            target_table = config["table"]

            print(f"\nProcessing: {filename}")

            # 1. Validar estructura
            validate_source(
                source_path,
                config["columns"]
            )

            # 2. Cargar CSV como texto en STAGING
            escaped_path = str(source_path).replace(
                "'", "''"
            )

            con.execute(f"""
                CREATE OR REPLACE TABLE
                staging.{target_table} AS
                SELECT *
                FROM read_csv(
                    '{escaped_path}',
                    header = true,
                    all_varchar = true
                )
            """)

            # 3. Obtener registros cargados
            row_count = con.execute(
                f"SELECT COUNT(*) FROM staging.{target_table}"
            ).fetchone()[0]

            # 4. Registrar auditoria
            con.execute("""
                INSERT INTO staging.etl_load_audit
                VALUES (?, ?, ?, ?, ?, ?)
            """, [
                batch_id,
                filename,
                target_table,
                row_count,
                "SUCCESS",
                datetime.now()
            ])

            total_rows += row_count

            print(
                f"SUCCESS | {target_table} | "
                f"{row_count} records"
            )

        con.execute("COMMIT")

        print("\n" + "=" * 55)
        print("ETL STAGING COMPLETED SUCCESSFULLY")
        print("=" * 55)
        print(f"Batch: {batch_id}")
        print(f"Files processed: {len(SOURCES)}")
        print(f"Total records loaded: {total_rows}")

    except Exception as error:

        con.execute("ROLLBACK")

        print("\nETL FAILED")
        print(f"Error: {error}")
        raise

    finally:
        con.close()


if __name__ == "__main__":
    main()
