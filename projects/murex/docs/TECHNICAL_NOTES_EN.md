# MUREX DataMart & Financial Reporting — Technical Architecture

## 1. Purpose

This project demonstrates a generic financial DataMart and reporting architecture using synthetic trading and settlement records.

It is an independent technical portfolio simulation. It does not reproduce the proprietary MUREX data model, official database structures, APIs, or any financial institution's production environment.

The objective is to demonstrate practical data engineering capabilities involving data ingestion, validation, transformation, reconciliation, risk monitoring and financial reporting.

## 2. Technology stack

| Component | Technology | Responsibility |
|---|---|---|
| Source data | CSV | Synthetic financial and reference records |
| Data processing | Python | Database creation, loading and validation |
| Analytical database | DuckDB | Storage and analytical query execution |
| Transformation layer | SQL | Data modelling and reporting views |
| Backend | Python / Flask | Reporting API and application routing |
| Frontend | HTML / CSS / JavaScript | Dashboard interface |
| Visualization | Chart.js | Financial charts and indicators |

## 3. High-level architecture

The solution is organized into five logical layers:

1. Source data.
2. Data ingestion and staging.
3. Core analytical DataMart.
4. SQL reporting and control views.
5. API and dashboard presentation.

```mermaid
flowchart TD
    subgraph SOURCE["1. Source Data"]
        A[Trades CSV]
        B[Instruments CSV]
        C[Counterparties CSV]
        D[Market Prices CSV]
        E[Cashflows CSV]
    end

    subgraph PROCESS["2. Data Processing"]
        F[Python ingestion]
        G[Staging validation]
        H[Core transformation]
    end

    subgraph DATA["3. Analytical DataMart"]
        I[(DuckDB)]
        J[Core tables]
    end

    subgraph REPORTS["4. Reporting Layer"]
        K[Trade Enriched]
        L[Daily Position]
        M[Cashflow Reconciliation]
        N[Data Quality]
        O[Counterparty Exposure]
        P[Counterparty Risk]
        Q[Reconciliation Summary and KPIs]
    end

    subgraph PRESENTATION["5. Presentation Layer"]
        R[Flask API]
        S[HTML CSS JavaScript]
        T[Chart.js Dashboard]
    end

    A --> F
    B --> F
    C --> F
    D --> F
    E --> F
    F --> G
    G --> H
    H --> I
    I --> J

    J --> K
    J --> L
    J --> M
    J --> N
    J --> O
    J --> Q
    O --> P

    K --> R
    L --> R
    M --> R
    N --> R
    P --> R
    Q --> R

    R --> S
    S --> T
```

## 4. Data ingestion and staging

Synthetic CSV files represent the source information required by the reporting model.

| Source | Description |
|---|---|
| trades.csv | Trading activity and transaction attributes |
| instruments.csv | Instrument and product reference information |
| counterparties.csv | Counterparty reference information |
| market_prices.csv | Market price factors |
| cashflows.csv | Expected and settled cashflow information |

Python scripts handle database initialization, table creation, source loading and staging validation.

The staging inspection script checks the available staging tables, their column definitions and record counts.

The core transformation script loads reference and transaction records from staging into the analytical tables.

The transformation includes trimming and normalizing text fields, date and numeric casting, reference joins, status filtering and conflict handling.

The transformation is executed inside a database transaction and commits when successful. On failure, the script attempts to roll back the transaction.

The staging process is intended to identify data problems before records are transformed into the analytical model.

## 5. Core DataMart

The analytical database is implemented using DuckDB.

The current database inventory contains six physical tables in the `core` schema:

| Table | Responsibility |
|---|---|
| `core.dim_counterparty` | Counterparty reference information |
| `core.dim_instrument` | Instrument reference information |
| `core.fact_trade` | Synthetic trade records |
| `core.fact_market_price` | Synthetic market-price records |
| `core.fact_cashflow` | Synthetic cashflow records |
| `core.counterparty_risk_limits` | Illustrative counterparty limits by currency |

The core model separates source information from reporting logic, allowing analytical queries to reuse consistent data structures.

### 5.1 Schema implementation note

The current DuckDB database contains `counterparty_type` in `core.dim_counterparty`. The `06_transform_core.py` script also expects and loads this column.

However, the current `06_duckdb_schema.sql` definition does not include `counterparty_type`.

The database also contains the `market_price` column in `core.fact_market_price`. The transformation reads the source `price_factor` and inserts it into that target column.

The current table-creation script uses `CREATE TABLE IF NOT EXISTS`. This statement does not alter an existing table when its definition differs from the SQL definition.

Consequently, executing the schema script does not automatically reconcile the observed differences between an existing database and the schema file.

These differences are documented as implementation alignment items. They have not been silently treated as resolved.

### 5.2 Initial PostgreSQL schema

The project also contains `01_schema.sql`, which is labelled for PostgreSQL 14+.

It represents a separate initial relational schema design. It differs from the current DuckDB model in several areas, including table definitions, market-price structure and cashflow status constraints.

It contains destructive `DROP VIEW` and `DROP TABLE` statements and must not be treated as the current DuckDB initialization script.

## 6. SQL transformation and reporting layer

SQL views provide reusable reporting datasets for the Flask application.

### Main reporting views

| View | Purpose |
|---|---|
| `main.vw_trade_enriched` | Enriched trade-level reporting |
| `main.vw_daily_position` | Daily position and valuation reporting |
| `main.vw_cashflow_reconciliation` | Settlement variance and operational reconciliation classification |
| `main.vw_data_quality_exceptions` | Operational data-quality exceptions |
| `main.vw_counterparty_exposure` | Counterparty exposure and concentration reporting |

### Core reporting views

| View | Purpose |
|---|---|
| `core.vw_cashflow_reconciliation` | Detailed expected-versus-settled cashflow reconciliation |
| `core.vw_reconciliation_summary` | Aggregated reconciliation results |
| `core.vw_reconciliation_kpis` | Reconciliation indicators |
| `core.vw_counterparty_risk` | Counterparty limit utilization and risk classification |

The database contains two views named `vw_cashflow_reconciliation`, one in `main` and another in `core`. They have different calculations, output columns and classification logic.

These views must be referenced using their full schema-qualified names.

## 7. Financial reporting and operational controls

### 7.1 Trade reporting

The enriched trade view combines transaction information with relevant instrument and counterparty attributes.

It includes signed notional, available market-price information and an illustrative market-value calculation.

It supports trade-level analysis and operational reporting.

### 7.2 Daily position reporting

Daily positions aggregate trading activity by relevant reporting dimensions, including trade date, book, product and currency.

The view calculates active trade counts, net signed notional and illustrative market value.

Cancelled and matured trades are not included in the active position calculations.

The demonstration includes a simplified market-value calculation.

This calculation is illustrative and must not be interpreted as a production valuation methodology.

### 7.3 Cashflow reconciliation

The project contains two reconciliation views with different purposes.

**Main reconciliation view — `main.vw_cashflow_reconciliation`**

This view provides expected and settled amounts, settlement variance and an operational reconciliation classification.

Its SQL classification includes:

- `MATCHED`
- `PENDING`
- `PARTIAL / REVIEW`
- `FAILED / REVIEW`
- `MISMATCH / REVIEW`

The MATCHED condition uses an absolute settlement variance tolerance of 0.01.

**Core reconciliation view — `core.vw_cashflow_reconciliation`**

This view provides a detailed reconciliation dataset with:

- Effective settled amount.
- Outstanding amount.
- Absolute variance.
- Reconciliation result.

Its classifications include:

- `NOT_SETTLED`
- `MATCHED`
- `PARTIAL_SETTLEMENT`
- `SETTLEMENT_DIFFERENCE`

The core view treats a null settled amount as zero for its arithmetic fields. The reconciliation classification still identifies a null settled amount as `NOT_SETTLED`.

The documented settlement tolerance is 0.01.

**Status alignment caveat**

The current core transformation accepts `EXPECTED`, `SETTLED`, `PARTIAL` and `CANCELLED` cashflow statuses.

The SQL definition of `main.vw_cashflow_reconciliation` also contains a `FAILED / REVIEW` branch. The current transformation does not accept `FAILED`, so this branch is not supported by the current loading logic.

The two views should not be interpreted as identical reconciliation implementations.

### 7.4 Reconciliation summary and KPIs

`core.vw_reconciliation_summary` aggregates reconciliation results by currency and result classification.

It reports cashflow counts, expected amounts, settled amounts, outstanding amounts and total variance.

`core.vw_reconciliation_kpis` provides consolidated counts for total, matched, partial, pending and difference cashflows.

### 7.5 Data-quality controls

The project includes validation and exception reporting for relevant data-quality conditions.

The reviewed reporting SQL includes:

- Missing market prices for active trades.
- Invalid value dates.
- Nonzero settlement variances.
- Cancelled trades associated with cashflows.

The purpose is to make operational exceptions visible for review.

The exception view is a reporting mechanism; it should not be interpreted as a complete enterprise data-quality framework.

### 7.6 Counterparty exposure and risk monitoring

The counterparty exposure view aggregates active trade information by counterparty and currency.

The exposure calculation includes:

- Active trade count.
- Net signed notional.
- Signed illustrative market value.
- Gross illustrative market value.
- Exposure concentration percentage by currency.

The counterparty risk view combines this exposure dataset with configured demonstration limits.

The main indicators include:

- Counterparty exposure by currency.
- Configured demonstration limit.
- Limit utilization percentage.
- Available limit.
- Risk classification.
- Treasury risk alerts.

The demonstration uses the following classifications:

| Status | Interpretation |
|---|---|
| NORMAL | Utilization below the warning threshold |
| WARNING | Utilization at or above the configured warning threshold |
| CRITICAL | Utilization at or above the configured critical threshold |
| NO_LIMIT | Exposure without a configured limit |

The SQL uses a provisional warning threshold of 80% and a critical threshold of 100%.

Limits are maintained separately by counterparty and currency.

All configured TEST limits and thresholds are illustrative. They are not approved credit limits.

## 8. Backend and reporting API

The backend is implemented with Python and Flask.

The application connects to the DuckDB database using a read-only connection for dashboard reporting.

The backend exposes the following endpoints:

| Endpoint | Responsibility |
|---|---|
| `/` | Dashboard interface |
| `/api/health` | Database connection status |
| `/api/dashboard` | Consolidated reporting datasets |
| `/api/report/<report_name>` | Individual reporting dataset |

The API retrieves information from the configured SQL reporting views and returns JSON responses.

This design separates data storage and reporting logic from the dashboard presentation.

## 9. Dashboard and visualization

The frontend uses HTML, CSS and JavaScript.

Chart.js provides graphical representations of financial reporting indicators.

The dashboard includes:

- Overview KPIs.
- Settlement status distribution.
- Financial analytics.
- Trade Blotter.
- Daily Position.
- Cashflow Reconciliation.
- Reconciliation Summary.
- Data Quality.
- Counterparty Risk.
- Treasury Risk Alerts.

Risk reporting includes filters for counterparty, currency and risk status.

The responsive layout adapts the dashboard to smaller screens, with vertically arranged KPI cards, adjusted charts and horizontally scrollable report tables.

## 10. Data controls and technical considerations

The demonstration includes the following controls and implementation features, according to the reviewed SQL and Python scripts:

- Primary and foreign keys in the DuckDB core model.
- CHECK constraints for trade status, BUY/SELL and positive notional.
- Unique source trade reference.
- Unique identifiers and keys for relevant fact records.
- Reference joins during core transformation.
- Date and numeric casting during ingestion and transformation.
- Conflict handling through `ON CONFLICT DO NOTHING`.
- Transaction handling in the core transformation script.
- Settlement tolerance of 0.01 in reconciliation logic.
- Detection of settlement variances and cashflows linked to cancelled trades.
- Read-only database connection in the Flask reporting application.

These controls should be understood in the context of the demonstration schema and its implemented SQL scripts.

### 10.1 Known implementation alignment items

The technical review identified the following differences:

| Area | Observation |
|---|---|
| Counterparty dimension | The existing DuckDB database contains `counterparty_type`; the current DuckDB schema script does not define it |
| Core transformation | The transformation expects `counterparty_type` when inserting counterparties |
| Market prices | The source transformation reads `price_factor` and loads it into the target `market_price` column |
| Cashflow statuses | The current transformation accepts `CANCELLED`, while the main reconciliation SQL includes a `FAILED` classification |
| Reconciliation views | Main and core reconciliation views have different calculations and output classifications |
| Initial schema | The PostgreSQL-oriented `01_schema.sql` is not identical to the current DuckDB schema |

These items are recorded for transparency. They do not establish that the current dashboard is unavailable or that the database should be rebuilt.

They must not be interpreted as a complete production control framework.

## 11. Production-readiness considerations

A real MUREX implementation would require institution-approved technical and business definitions.

Important considerations include:

- Approved, version-specific MUREX data dictionary.
- Physical and logical DataMart model.
- Business definitions and reporting requirements.
- Event and transaction-status treatment.
- Valuation and sign conventions.
- Cutoff dates and time-zone rules.
- Extraction schedules and dependencies.
- Reprocessing and recovery controls.
- Data lineage and reconciliation traceability.
- Access management and security policies.

The synthetic table names, business rules and calculations in this project must not be assumed to exist in a production MUREX environment.

## 12. Technical scope and limitations

This is a local demonstration application built around synthetic financial records.

The implementation demonstrates data engineering and financial reporting concepts, but does not establish:

- Connectivity to a real MUREX environment.
- Production-grade financial valuation.
- Real counterparty credit approval.
- Production deployment or enterprise security.
- Real-time market-data integration.

## 13. Technical summary

The project demonstrates an end-to-end analytical workflow:

1. Ingest synthetic financial source data.
2. Validate and organize records in staging.
3. Transform records into the DuckDB analytical model.
4. Store financial and reference information in core tables.
5. Transform data through SQL reporting views.
6. Apply reconciliation and data-quality controls.
7. Monitor counterparty exposure and illustrative credit limits.
8. Publish reporting datasets through Flask.
9. Visualize financial indicators through an interactive dashboard.

The architecture illustrates how data engineering, SQL modelling, backend development and financial reporting can work together in a controlled analytical solution.