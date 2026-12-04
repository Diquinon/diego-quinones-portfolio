
from flask import Flask, jsonify, render_template
import duckdb
from pathlib import Path
from decimal import Decimal
from datetime import date, datetime

app = Flask(__name__)

# ==========================================
# DATABASE CONFIGURATION
# ==========================================

PROJECT_DIR = Path(__file__).resolve().parent.parent

DB_PATH = PROJECT_DIR / "database" / "murex_datamart.duckdb"


# ==========================================
# AVAILABLE REPORTING VIEWS
# ==========================================

REPORTS = {
    "trade_blotter": "main.vw_trade_enriched",
    "daily_position": "main.vw_daily_position",
    "cashflow_reconciliation": "core.vw_cashflow_reconciliation",
    "reconciliation_summary": "core.vw_reconciliation_summary",
    "reconciliation_kpis": "core.vw_reconciliation_kpis",
    "data_quality": "main.vw_data_quality_exceptions",
    "counterparty_exposure": "main.vw_counterparty_exposure",
    "counterparty_risk": "core.vw_counterparty_risk"
}


# ==========================================
# DATABASE CONNECTION
# ==========================================

def get_connection():

    if not DB_PATH.exists():
        raise FileNotFoundError(
            f"Database not found: {DB_PATH}"
        )

    return duckdb.connect(str(DB_PATH), read_only=True)


# ==========================================
# DATA SERIALIZATION
# ==========================================

def serialize_value(value):

    if isinstance(value, (date, datetime)):
        return value.isoformat()

    if isinstance(value, Decimal):
        return float(value)

    return value


# ==========================================
# GENERIC REPORT QUERY
# ==========================================

def get_report(connection, view_name):

    cursor = connection.execute(
        f"SELECT * FROM {view_name} LIMIT 200"
    )

    columns = [
        description[0]
        for description in cursor.description
    ]

    rows = cursor.fetchall()

    data = []

    for row in rows:

        record = {}

        for column, value in zip(columns, row):
            record[column] = serialize_value(value)

        data.append(record)

    return {
        "columns": columns,
        "total_records": len(data),
        "data": data
    }


# ==========================================
# HOME / DASHBOARD WEB INTERFACE
# ==========================================

@app.route("/")
def home():

    return render_template("index.html")


# ==========================================
# DATABASE HEALTH
# ==========================================

@app.route("/api/health")
def health():

    con = None

    try:

        con = get_connection()

        con.execute("SELECT 1").fetchone()

        return jsonify({
            "status": "CONNECTED",
            "database": DB_PATH.name
        })

    except Exception as error:

        return jsonify({
            "status": "ERROR",
            "message": str(error)
        }), 500

    finally:

        if con is not None:
            con.close()


# ==========================================
# ALL DASHBOARD REPORTS
# ==========================================

@app.route("/api/dashboard")
def dashboard_data():

    con = None

    try:

        con = get_connection()

        results = {}

        for report_name, view_name in REPORTS.items():

            results[report_name] = get_report(
                con,
                view_name
            )

        return jsonify(results)

    except Exception as error:

        return jsonify({
            "status": "ERROR",
            "message": str(error)
        }), 500

    finally:

        if con is not None:
            con.close()


# ==========================================
# INDIVIDUAL REPORT
# ==========================================

@app.route("/api/report/<report_name>")
def individual_report(report_name):

    if report_name not in REPORTS:

        return jsonify({
            "error": "Report not found"
        }), 404

    con = None

    try:

        con = get_connection()

        result = get_report(
            con,
            REPORTS[report_name]
        )

        return jsonify(result)

    except Exception as error:

        return jsonify({
            "error": str(error)
        }), 500

    finally:

        if con is not None:
            con.close()


# ==========================================
# APPLICATION START
# ==========================================

if __name__ == "__main__":

    print("=" * 55)
    print("MUREX DATAMART REPORTING API")
    print("=" * 55)

    print(f"Database: {DB_PATH}")
    print(f"Available reports: {len(REPORTS)}")

    app.run(
        host="127.0.0.1",
        port=5000,
        debug=True
    )
