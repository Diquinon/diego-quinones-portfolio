# Data Dictionary / Diccionario de datos

**Project:** MUREX DataMart & Financial Reporting — Demonstration Project  
**Data classification:** Synthetic / Fictitious  
**Database:** DuckDB

> All entities, identifiers and financial amounts are fictitious. Amounts and business rules are illustrative. This project does not reproduce the proprietary MUREX data model.

## 1. Database structure

The current DuckDB database contains two schemas:

- `core`: analytical tables and reconciliation/risk reporting views.
- `main`: trade, position, data-quality and counterparty exposure reporting views.

### Core physical tables

| Table | Description |
|---|---|
| `core.dim_counterparty` | Synthetic counterparty reference information |
| `core.dim_instrument` | Financial instrument reference information |
| `core.fact_trade` | Synthetic trading transactions |
| `core.fact_market_price` | Synthetic instrument market prices |
| `core.fact_cashflow` | Expected and settled cashflows |
| `core.counterparty_risk_limits` | Illustrative counterparty limits by currency |

## 2. Dimensions

### `core.dim_counterparty`

| Column | Meaning |
|---|---|
| `counterparty_id` | Synthetic counterparty key |
| `counterparty_name` | Fictitious legal/entity name |
| `counterparty_type` | BANK, CORPORATE or FUND |
| `country_code` | Country code |

**Implementation note:** The current DuckDB database contains `counterparty_type`, and the core transformation expects this column. However, the current `06_duckdb_schema.sql` definition does not include it. The schema definition and the existing database therefore require alignment.

### `core.dim_instrument`

| Column | Meaning |
|---|---|
| `instrument_id` | Synthetic instrument key |
| `product_type` | FX_SPOT, FX_FORWARD, FIXED_INCOME or IRS |
| `instrument_name` | Human-readable synthetic instrument |
| `base_currency` | Instrument base currency |
| `quote_currency` | Instrument quote currency |
| `maturity_date` | Contract maturity, where applicable |

## 3. Fact tables

### `core.fact_trade`

One row per synthetic trade.

| Column | Meaning |
|---|---|
| `trade_id` | Internal demonstration trade key |
| `source_trade_ref` | Synthetic source trade reference |
| `trade_date` | Trade date |
| `value_date` | Value date |
| `book_code` | Trading book |
| `counterparty_id` | Counterparty reference |
| `instrument_id` | Instrument reference |
| `buy_sell` | BUY or SELL |
| `notional` | Positive transaction notional |
| `currency` | Transaction currency |
| `trade_status` | ACTIVE, CANCELLED or MATURED |

`notional` is stored as a positive magnitude. The `buy_sell` attribute determines the signed amount used in reporting.

Cancelled trades are excluded from active position totals.

### `core.fact_market_price`

One row per synthetic instrument and price date.

| Column | Meaning |
|---|---|
| `price_id` | Synthetic price record identifier |
| `instrument_id` | Instrument reference |
| `price_date` | Market price date |
| `market_price` | Simplified synthetic market price factor |
| `price_source` | Synthetic price source |

The transformation obtains the source value from `staging.raw_market_prices.price_factor` and loads it into `core.fact_market_price.market_price`.

The reporting view exposes this value as `price_factor`.

This is a simplified synthetic factor used to demonstrate reporting joins and arithmetic. It is not a production market-price or valuation methodology.

### `core.fact_cashflow`

One row per synthetic cashflow.

| Column | Meaning |
|---|---|
| `cashflow_id` | Cashflow identifier |
| `trade_id` | Related trade |
| `due_date` | Expected settlement date |
| `currency` | Cashflow currency |
| `expected_amount` | Expected settlement amount |
| `settled_amount` | Actual settled amount; nullable |
| `settlement_status` | EXPECTED, SETTLED, PARTIAL or CANCELLED |

The transformation accepts the statuses `EXPECTED`, `SETTLED`, `PARTIAL` and `CANCELLED`.

`settled_amount` is nullable until settlement. The sample data includes pending and partially settled cases.

### `core.counterparty_risk_limits`

Stores illustrative limits separately by counterparty and currency.

| Column | Meaning |
|---|---|
| `counterparty_name` | Fictitious counterparty name |
| `currency` | Limit currency |
| `approved_limit` | Configured demonstration limit |
| `warning_threshold_pct` | Warning threshold percentage |
| `critical_threshold_pct` | Critical threshold percentage |
| `effective_date` | Effective date of the configured limit |
| `limit_source` | Source label; TEST for demonstration values |

The combination of `counterparty_name` and `currency` identifies a limit record.

All configured TEST limits and thresholds are illustrative. They are not real approved credit limits.

## 4. Reporting views

The reporting layer exposes nine views across the `main` and `core` schemas.

| View | Grain | Purpose |
|---|---|---|
| `main.vw_trade_enriched` | One row per trade | Trade reporting enriched with instrument, counterparty and available market-price information |
| `main.vw_daily_position` | Trade date × book × product × currency | Active-trade position summary |
| `main.vw_cashflow_reconciliation` | One row per cashflow | Settlement variance and operational reconciliation classification |
| `main.vw_data_quality_exceptions` | One row per exception | Operational data-quality exception register |
| `main.vw_counterparty_exposure` | Counterparty × currency | Exposure, gross market value and exposure concentration |
| `core.vw_cashflow_reconciliation` | One row per cashflow | Detailed expected-versus-settled reconciliation |
| `core.vw_reconciliation_summary` | Reconciliation result × currency | Aggregated settlement amounts and variances |
| `core.vw_reconciliation_kpis` | One consolidated KPI record | Reconciliation indicators |
| `core.vw_counterparty_risk` | Counterparty × currency | Exposure, configured limit, utilization and risk classification |

The reporting views are consumed by the Flask API and displayed in the financial reporting dashboard.

### 4.1 Main cashflow reconciliation

`main.vw_cashflow_reconciliation` provides:

- Expected and settled amounts.
- Settlement variance.
- Settlement status.
- Reconciliation result.

Its classification logic includes:

| Result | Meaning |
|---|---|
| `MATCHED` | SETTLED and variance within the 0.01 tolerance |
| `PENDING` | EXPECTED settlement |
| `PARTIAL / REVIEW` | PARTIAL settlement |
| `FAILED / REVIEW` | FAILED settlement |
| `MISMATCH / REVIEW` | Other conditions requiring review |

**Implementation caveat:** The current core transformation accepts `EXPECTED`, `SETTLED`, `PARTIAL` and `CANCELLED`, not `FAILED`. Therefore, the `FAILED / REVIEW` branch exists in the SQL definition but is not supported by the current transformation's accepted status list.

### 4.2 Core cashflow reconciliation

`core.vw_cashflow_reconciliation` provides a separate detailed reconciliation dataset.

It calculates:

- `effective_settled_amount`: settled amount with null values treated as zero.
- `outstanding_amount`: expected amount minus effective settled amount.
- `variance`: absolute difference between expected and effective settled amounts.
- `reconciliation_result`: reconciliation classification.

Its classifications are:

| Result | Meaning |
|---|---|
| `NOT_SETTLED` | No settled amount is available |
| `MATCHED` | Absolute difference is within 0.01 |
| `PARTIAL_SETTLEMENT` | PARTIAL status with a difference above tolerance |
| `SETTLEMENT_DIFFERENCE` | Other non-matching conditions |

The SQL evaluates the MATCHED condition before PARTIAL_SETTLEMENT. Consequently, a partial settlement with a difference within tolerance is classified as MATCHED.

These two reconciliation views serve different reporting purposes and must not be interpreted as identical datasets.

### 4.3 Reconciliation summary

`core.vw_reconciliation_summary` aggregates:

- Number of cashflows.
- Expected amounts.
- Settled amounts.
- Outstanding amounts.
- Total absolute variance.

The aggregation is grouped by reconciliation result and currency.

### 4.4 Reconciliation KPIs

`core.vw_reconciliation_kpis` provides:

- Total cashflows.
- Matched cashflows.
- Partial cashflows.
- Pending cashflows.
- Difference cashflows.

### 4.5 Counterparty exposure

`main.vw_counterparty_exposure` aggregates active trades by counterparty and currency.

The main indicators are:

| Field | Meaning |
|---|---|
| `active_trades` | Number of active trades |
| `net_signed_notional` | Net signed notional |
| `illustrative_market_value` | Sum of signed illustrative market values |
| `gross_market_value` | Sum of absolute illustrative market values |
| `exposure_concentration_pct` | Counterparty gross exposure as a percentage of total exposure in the same currency |

### 4.6 Counterparty risk

`core.vw_counterparty_risk` combines counterparty exposure with configured demonstration limits.

| Field | Meaning |
|---|---|
| `exposure_amount` | Gross illustrative market value |
| `approved_limit` | Configured demonstration limit |
| `limit_utilization_pct` | Exposure as a percentage of the configured limit |
| `available_limit` | Configured limit less exposure |
| `risk_status` | Classification based on configured thresholds |

#### Risk classifications

| Status | Meaning |
|---|---|
| `NORMAL` | Utilization below the warning threshold |
| `WARNING` | Utilization at or above the configured warning threshold |
| `CRITICAL` | Utilization at or above the configured critical threshold |
| `NO_LIMIT` | Exposure without a configured limit |

The demonstration uses a provisional warning threshold of 80% and a critical threshold of 100%.

Limits are maintained separately by counterparty and currency.

The configured TEST limits and thresholds are illustrative values. They are not real approved credit limits.

## 5. Business rules and caveats

1. BUY represents positive signed notional; SELL represents negative signed notional.
2. Cancelled trades are excluded from active position and exposure calculations.
3. Reconciliation tolerance is 0.01 in transaction currency.
4. A missing settlement is treated as pending in the core reconciliation view.
5. The simplified `illustrative_market_value` is not a fair-value, P&L, risk, regulatory or accounting valuation.
6. No FX conversion or cross-currency aggregation is performed.
7. The current transformation accepts `CANCELLED` cashflow status, while the main reconciliation SQL also contains a `FAILED` classification branch.
8. Counterparty risk limits are demonstration values and must not be interpreted as approved credit limits.
9. Risk thresholds are configurable demonstration rules, not institutional credit policies.
10. The current DuckDB database contains `counterparty_type`, but the current `06_duckdb_schema.sql` does not define it.
11. `01_schema.sql` is a separate PostgreSQL-oriented initial schema and is not the current DuckDB schema definition.
12. No production MUREX field, table, event, workflow or valuation convention is asserted.

## 6. Data-quality and reconciliation concepts

The project demonstrates controls and reporting for:

- Missing market prices.
- Invalid dates.
- Settlement variances.
- Pending and partial settlements.
- Cashflows associated with cancelled trades.

The exception and reconciliation views provide information for operational review.

The existence of a conceptual control in documentation does not imply that every possible data-quality condition is implemented in every processing layer.

## 7. Technical interpretation

This dictionary describes the conceptual entities, physical structures observed in the current DuckDB database, reporting datasets and business rules used by the demonstration project.

Some differences remain between the existing DuckDB database, the current schema-creation script and the transformation logic. These differences are documented rather than silently treated as resolved.

For an implementation connected to a real MUREX environment, the data dictionary must be validated against the institution-approved source definitions, physical data model, business rules and reporting requirements.

The names and definitions in this document must not be treated as official MUREX structures.