
import duckdb

DB_PATH = "database/murex_datamart.duckdb"


def main():

    con = duckdb.connect(DB_PATH, read_only=True)

    try:
        print("=" * 60)
        print("MUREX DATAMART - CASHFLOW RECONCILIATION")
        print("=" * 60)

        query = """
        SELECT
            cashflow_id,
            trade_id,
            due_date,
            currency,
            expected_amount,
            settled_amount,
            ABS(expected_amount - settled_amount) AS variance,
            settlement_status
        FROM core.fact_cashflow
        WHERE settled_amount IS NOT NULL
          AND ABS(expected_amount - settled_amount) > 0.01
        ORDER BY due_date, trade_id
        """

        results = con.execute(query).fetchall()

        print("\nRECONCILIATION EXCEPTIONS")
        print("-" * 60)

        if not results:
            print("No reconciliation exceptions found.")

        for row in results:
            print(f"""
Cashflow ID: {row[0]}
Trade ID: {row[1]}
Due Date: {row[2]}
Currency: {row[3]}
Expected Amount: {row[4]}
Settled Amount: {row[5]}
Variance: {row[6]}
Settlement Status: {row[7]}
{"-" * 60}
""")

        print(f"TOTAL RECONCILIATION EXCEPTIONS: {len(results)}")

        print("\nRECONCILIATION VALIDATION COMPLETED")

    except Exception as error:
        print("\nRECONCILIATION VALIDATION FAILED")
        print(f"Error: {error}")
        raise

    finally:
        con.close()


if __name__ == "__main__":
    main()
