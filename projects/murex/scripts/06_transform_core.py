
from pathlib import Path
import duckdb

# ============================================================
# MUREX DATAMART - STAGING TO CORE
# ============================================================

BASE_DIR = Path(__file__).resolve().parents[1]
DB_PATH = BASE_DIR / "database" / "murex_datamart.duckdb"
REPORT_DIR = BASE_DIR / "reports"
REPORT_DIR.mkdir(exist_ok=True)

def main():

    print("=" * 60)
    print("MUREX DATAMART - CORE TRANSFORMATION")
    print("=" * 60)

    con = duckdb.connect(str(DB_PATH))

    try:
        con.execute("BEGIN TRANSACTION")

        # ----------------------------------------------------
        # 1. DIMENSION: COUNTERPARTIES
        # ----------------------------------------------------

        print("\n1. Loading dim_counterparty...")

        con.execute("""
            INSERT INTO core.dim_counterparty
            SELECT
                TRIM(counterparty_id),
                TRIM(counterparty_name),
                UPPER(TRIM(counterparty_type)),
                UPPER(TRIM(country_code))
            FROM staging.raw_counterparties
            WHERE TRIM(counterparty_id) <> ''
              AND TRIM(counterparty_name) <> ''
            ON CONFLICT DO NOTHING
        """)

        # ----------------------------------------------------
        # 2. DIMENSION: INSTRUMENTS
        # ----------------------------------------------------

        print("2. Loading dim_instrument...")

        con.execute("""
            INSERT INTO core.dim_instrument
            SELECT
                TRIM(instrument_id),
                TRIM(product_type),
                TRIM(instrument_name),
                UPPER(TRIM(base_currency)),
                NULLIF(UPPER(TRIM(quote_currency)), ''),
                TRY_CAST(NULLIF(TRIM(maturity_date), '') AS DATE)
            FROM staging.raw_instruments
            WHERE TRIM(instrument_id) <> ''
              AND TRIM(instrument_name) <> ''
            ON CONFLICT DO NOTHING
        """)

        # ----------------------------------------------------
        # 3. FACT: TRADES
        # ----------------------------------------------------

        print("3. Loading fact_trade...")

        con.execute("""
            INSERT INTO core.fact_trade
            SELECT
                TRIM(t.trade_id),
                TRIM(t.source_trade_ref),
                TRY_CAST(t.trade_date AS DATE),
                TRY_CAST(t.value_date AS DATE),
                TRIM(t.book_code),
                TRIM(t.counterparty_id),
                TRIM(t.instrument_id),
                UPPER(TRIM(t.buy_sell)),
                TRY_CAST(t.notional AS DECIMAL(20,2)),
                UPPER(TRIM(t.currency)),
                UPPER(TRIM(t.trade_status))
            FROM staging.raw_trades t
            INNER JOIN core.dim_counterparty cp
                ON TRIM(t.counterparty_id) = cp.counterparty_id
            INNER JOIN core.dim_instrument i
                ON TRIM(t.instrument_id) = i.instrument_id
            WHERE TRY_CAST(t.trade_date AS DATE) IS NOT NULL
              AND TRY_CAST(t.value_date AS DATE) >=
                  TRY_CAST(t.trade_date AS DATE)
              AND TRY_CAST(t.notional AS DECIMAL(20,2)) > 0
              AND UPPER(TRIM(t.buy_sell)) IN ('BUY', 'SELL')
              AND UPPER(TRIM(t.trade_status)) IN
                  ('ACTIVE', 'CANCELLED', 'MATURED')
            ON CONFLICT DO NOTHING
        """)

        # ----------------------------------------------------
        # 4. FACT: MARKET PRICES
        # ----------------------------------------------------

        print("4. Loading fact_market_price...")

        con.execute("""
            INSERT INTO core.fact_market_price
            SELECT
                CONCAT(
                    TRIM(p.instrument_id), '_',
                    CAST(TRY_CAST(p.price_date AS DATE) AS VARCHAR)
                ),
                TRIM(p.instrument_id),
                TRY_CAST(p.price_date AS DATE),
                TRY_CAST(p.price_factor AS DECIMAL(20,8)),
                TRIM(p.price_source)
            FROM staging.raw_market_prices p
            INNER JOIN core.dim_instrument i
                ON TRIM(p.instrument_id) = i.instrument_id
            WHERE TRY_CAST(p.price_date AS DATE) IS NOT NULL
              AND TRY_CAST(p.price_factor AS DECIMAL(20,8)) > 0
              AND TRIM(p.price_source) <> ''
            ON CONFLICT DO NOTHING
        """)

        # ----------------------------------------------------
        # 5. FACT: CASHFLOWS
        # ----------------------------------------------------

        print("5. Loading fact_cashflow...")

        con.execute("""
            INSERT INTO core.fact_cashflow
            SELECT
                TRIM(c.cashflow_id),
                TRIM(c.trade_id),
                TRY_CAST(c.due_date AS DATE),
                UPPER(TRIM(c.currency)),
                TRY_CAST(c.expected_amount AS DECIMAL(20,2)),
                TRY_CAST(NULLIF(TRIM(c.settled_amount), '')
                         AS DECIMAL(20,2)),
                UPPER(TRIM(c.settlement_status))
            FROM staging.raw_cashflows c
            INNER JOIN core.fact_trade t
                ON TRIM(c.trade_id) = t.trade_id
            WHERE TRY_CAST(c.due_date AS DATE) IS NOT NULL
              AND TRY_CAST(c.expected_amount AS DECIMAL(20,2))
                  IS NOT NULL
              AND UPPER(TRIM(c.settlement_status)) IN
                  ('EXPECTED', 'SETTLED', 'PARTIAL', 'CANCELLED')
            ON CONFLICT DO NOTHING
        """)

        # ----------------------------------------------------
        # 6. VALIDATION
        # ----------------------------------------------------

        print("\nCORE TABLE COUNTS")
        print("-" * 45)

        tables = [
            "dim_counterparty",
            "dim_instrument",
            "fact_trade",
            "fact_market_price",
            "fact_cashflow"
        ]

        total = 0

        for table in tables:
            count = con.execute(
                f"SELECT COUNT(*) FROM core.{table}"
            ).fetchone()[0]

            total += count
            print(f"{table:<25} {count:>5} records")

        con.execute("COMMIT")

        print("-" * 45)
        print(f"TOTAL CORE RECORDS: {total}")
        print("\nCORE TRANSFORMATION COMPLETED")

    except Exception as error:
        con.execute("ROLLBACK")
        print("\nTRANSFORMATION FAILED")
        print(f"Error: {error}")
        raise

    finally:
        con.close()


if __name__ == "__main__":
    main()
