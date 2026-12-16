
# Reporting Data Layer and Portfolio KPIs
## ETL / ELT Technical Documentation

**Project:** Data Engineering Portfolio  
**Author:** Diego Quiñones  
**Database:** DuckDB  
**Source layer:** CORE  
**Baseline Batch ID:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`  
**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

---

## 1. Purpose

This document describes the Reporting data layer implemented in the ETL / ELT project.

The Reporting layer provides business-oriented views built on top of the CORE dimensions and fact tables.

Its objectives are:

- Expose curated data for analytical consumption.
- Consolidate trade and counterparty information.
- Analyze market prices.
- Provide cashflow monitoring.
- Calculate portfolio-level KPIs.
- Reconcile reporting results against CORE.
- Validate reporting data consistency and integrity.
- Register reporting execution information in centralized audit.

---

## 2. Reporting Architecture

The Reporting layer consumes the validated CORE data model.

```text
                 CORE DATA LAYER
                       |
          +------------+------------+
          |            |            |
          v            v            v
    DIMENSIONS       FACT TABLES   REFERENCES
          |            |            |
          +------------+------------+
                       |
                       v
                REPORTING SQL
                       |
          +------------+------------+
          |            |            |
          v            v            v
     TRADE VIEW   EXPOSURE VIEW  MARKET VIEW
          |            |            |
          +------------+------------+
                       |
             +---------+---------+
             |                   |
             v                   v
       CASHFLOW VIEW         PORTFOLIO KPIs
             |                   |
             +---------+---------+
                       |
                       v
              REPORTING VALIDATION
                       |
                       v
               CENTRALIZED AUDIT
```

### 2.1 Source tables

The Reporting layer uses the following CORE tables:

| Table | Description |
|---|---|
| `dim_counterparty` | Counterparty master data. |
| `dim_instrument` | Instrument master data. |
| `fact_trade` | Validated trade records. |
| `fact_market_price` | Validated market price records. |
| `fact_cashflow` | Validated cashflow records. |

The views are created using:

`projects/etl-elt/sql/reporting/build_reporting.sql`

---

## 3. Reporting Views

The Reporting layer contains five business-oriented views.

### 3.1 vw_trade_reporting

**Purpose:** Provides an operational trade reporting view.

**Source:** `fact_trade`

The view includes:

| Attribute | Description |
|---|---|
| trade_id | Trade identifier. |
| counterparty_id | Counterparty identifier. |
| counterparty_name | Counterparty name. |
| country | Counterparty country. |
| risk_rating | Counterparty risk rating. |
| instrument_id | Instrument identifier. |
| instrument_type | Instrument classification. |
| instrument_description | Instrument description. |
| trade_date | Trade execution date. |
| maturity_date | Trade maturity date. |
| currency | Trade currency. |
| notional_amount | Trade notional amount. |
| trade_status | Trade status. |
| days_to_maturity | Days between current date and maturity date. |
| _batch_id | Source processing batch. |

**Business usage:**

- Operational trade monitoring.
- Trade maturity analysis.
- Counterparty and instrument reporting.
- Portfolio trade analysis.

### 3.2 vw_counterparty_exposure

**Purpose:** Consolidates trade exposure by counterparty.

**Sources:**

- `dim_counterparty`
- `fact_trade`

The view uses a LEFT JOIN to retain counterparties even when they have no associated trades.

| Attribute | Description |
|---|---|
| counterparty_id | Counterparty identifier. |
| counterparty_name | Counterparty name. |
| country | Counterparty country. |
| risk_rating | Counterparty risk rating. |
| status | Counterparty status. |
| trade_count | Number of associated trades. |
| gross_exposure | Sum of absolute trade notionals. |
| net_exposure | Sum of signed trade notionals. |
| currency_count | Number of distinct currencies. |

**Business usage:**

- Counterparty exposure analysis.
- Risk segmentation.
- Gross and net exposure monitoring.
- Currency diversification analysis.

### 3.3 vw_market_price_analysis

**Purpose:** Compares the latest and previous available market prices for each instrument.

**Sources:**

- `fact_market_price`
- `dim_instrument`

The implementation uses `ROW_NUMBER()` partitioned by instrument and ordered by price date and price identifier.

| Attribute | Description |
|---|---|
| instrument_id | Instrument identifier. |
| instrument_description | Instrument description. |
| latest_price_date | Latest available price date. |
| latest_market_price | Latest market price. |
| previous_price_date | Previous available price date. |
| previous_market_price | Previous market price. |
| price_change | Absolute price difference. |
| price_change_pct | Percentage price variation. |

The percentage variation is calculated as:

`((latest_market_price - previous_market_price) / ABS(previous_market_price)) * 100`

If the previous price is NULL or zero, the percentage variation is NULL.

**Business usage:**

- Market price monitoring.
- Price movement analysis.
- Instrument-level comparisons.
- Identification of missing previous prices.

### 3.4 vw_cashflow_reporting

**Purpose:** Provides cashflow information for payment monitoring.

**Source:** `fact_cashflow`

| Attribute | Description |
|---|---|
| cashflow_id | Cashflow identifier. |
| trade_id | Associated trade. |
| counterparty_id | Counterparty identifier. |
| counterparty_name | Counterparty name. |
| instrument_id | Instrument identifier. |
| payment_date | Scheduled payment date. |
| currency | Payment currency. |
| cashflow_amount | Cashflow amount. |
| cashflow_type | Cashflow classification. |
| payment_status | Payment status. |
| payment_alert | Derived payment alert. |

The `payment_alert` field classifies records using payment date and status.

| Condition | Alert |
|---|---|
| Payment date before current date and status not settled or paid | OVERDUE |
| Payment date equals current date and status not settled or paid | DUE_TODAY |
| Other cases | SCHEDULED |

**Business usage:**

- Payment monitoring.
- Outstanding cashflow analysis.
- Overdue payment identification.
- Cashflow reporting by trade and counterparty.

### 3.5 vw_portfolio_kpis

**Purpose:** Consolidates portfolio-level indicators into one reporting record.

**Sources:**

- `dim_counterparty`
- `dim_instrument`
- `fact_trade`
- `fact_cashflow`

| KPI | Description |
|---|---|
| total_counterparties | Total counterparties. |
| total_instruments | Total instruments. |
| total_trades | Total trades. |
| total_net_notional | Sum of signed trade notionals. |
| total_gross_notional | Sum of absolute trade notionals. |
| total_cashflows | Total cashflow records. |
| outstanding_cashflows | Cashflows whose status is not settled or paid. |
| overdue_cashflows | Outstanding cashflows with payment dates before the current date. |

The view uses scalar subqueries to calculate each KPI independently.

---

## 4. Portfolio KPI Definitions

### 4.1 Volume indicators

| KPI | Calculation |
|---|---|
| Total counterparties | COUNT of `dim_counterparty`. |
| Total instruments | COUNT of `dim_instrument`. |
| Total trades | COUNT of `fact_trade`. |
| Total cashflows | COUNT of `fact_cashflow`. |

### 4.2 Exposure indicators

**Net notional**

`SUM(notional_amount)`

Represents the signed sum of trade notionals.

**Gross notional**

`SUM(ABS(notional_amount))`

Represents the sum of absolute trade notionals.

### 4.3 Cashflow indicators

**Outstanding cashflows**

Counts records whose payment status is not SETTLED or PAID.

**Overdue cashflows**

Counts records with a payment date before the current date and a status other than SETTLED or PAID.

These indicators are calculated using the current database date.

---

## 5. Current Batch Reporting Results

**Baseline Batch ID:**

`42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

The Reporting views were built using the CORE data model.

| Reporting view | Records |
|---|---:|
| `vw_trade_reporting` | 97 |
| `vw_counterparty_exposure` | 15 |
| `vw_market_price_analysis` | 10 |
| `vw_cashflow_reporting` | 96 |
| `vw_portfolio_kpis` | 1 |
| **Total view records** | **219** |

The total is the sum of records returned by the five views. It is not a distinct source-record count because the views represent different business entities and aggregations.

### 5.1 Portfolio KPI snapshot

The documented batch returned:

| KPI | Value |
|---|---:|
| Total counterparties | 15 |
| Total instruments | 10 |
| Total trades | 97 |
| Total net notional | 250,045,543.26 |
| Total gross notional | 250,045,543.26 |
| Total cashflows | 96 |
| Outstanding cashflows | 57 |
| Overdue cashflows | 5 |

The notional values are expressed in the source data's numeric units. The KPI view does not perform currency conversion or consolidate amounts into a common currency.

---

## 6. Reporting Data Quality

The Reporting validation process is implemented in:

`projects/etl-elt/scripts/transform/validate_reporting.py`

It executes validation checks after building the Reporting views.

### 6.1 Validation categories

The 32 validation rules cover:

1. Reporting view existence.
2. Reporting record counts.
3. Identifier NULL checks.
4. Duplicate identifier checks.
5. Referential integrity.
6. Reporting-to-CORE reconciliation.
7. Portfolio KPI reconciliation.

### 6.2 Validation results

| Metric | Result |
|---|---:|
| Total validation rules | 32 |
| Passed rules | 32 |
| Failed rules | 0 |
| Execution errors | 0 |
| Overall status | PASS |

### 6.3 Referential integrity

The validation process checks:

- Trade-to-counterparty references.
- Trade-to-instrument references.
- Cashflow-to-trade references.
- Market-price-to-instrument references.

### 6.4 CORE reconciliation

The Reporting layer is reconciled against its CORE source tables.

The checks include:

- Trade reporting count.
- Cashflow reporting count.
- Counterparty reporting count.
- Portfolio trade count.
- Portfolio cashflow count.
- Portfolio counterparty count.
- Portfolio instrument count.
- Net notional.
- Gross notional.
- Outstanding cashflows.

All documented reconciliation checks passed.

---

## 7. Centralized Audit Integration

The Reporting build and validation process is registered in the centralized audit framework.

**Stage:** REPORTING

### 7.1 Original baseline execution

**Execution ID:**

`bbf7c669-b071-41d7-8657-e83c23903737`

**Parent CORE execution:**

`caa40cbb-a00e-4fea-a9bf-702430a7d332`

**Execution status:** SUCCESS

The execution records:

- Reporting validation totals.
- Passed, failed, and error counts.
- Individual validation results.
- Record counts for the five reporting views.
- Operational start and completion events.

The parent-child relationship connects REPORTING to CORE.

### 7.2 Unified lineage test execution

**Batch ID:**

`11111111-1111-4111-8111-111111111111`

**Execution ID:**

`da875721-4ffc-457d-8805-25f9dbccb6fd`

**Parent CORE execution:**

`4ca64fe6-9b12-47bd-b047-35e17d0d09c8`

**Execution status:** SUCCESS

The isolated test confirmed that REPORTING was registered under the same Batch ID as the preceding stages and maintained its CORE parent dependency.

The reporting validation outcome was:

| Metric | Result |
|---|---:|
| Total validation rules | 32 |
| Passed rules | 32 |
| Failed rules | 0 |
| Execution errors | 0 |
| Overall status | PASS |

The baseline and isolated test executions are separate records and must not be combined as one execution.

---

## 8. Business Applications

The Reporting layer provides a foundation for analytical use cases such as:

| Business area | Analytical application |
|---|---|
| Trading operations | Trade monitoring and maturity analysis. |
| Counterparty risk | Exposure analysis by counterparty. |
| Market data | Instrument price variation monitoring. |
| Treasury operations | Outstanding and overdue cashflow monitoring. |
| Portfolio management | Consolidated portfolio indicators. |

These are analytical use cases supported by the implemented views. They do not imply that a separate Power BI dashboard has already been deployed.

---

## 9. Technical Scope and Limitations

The current Reporting implementation provides:

- Five SQL reporting views.
- CORE-based reporting sources.
- Portfolio-level KPI calculations.
- Price variation calculations.
- Cashflow alert classification.
- Referential integrity validation.
- Reconciliation against CORE.
- Centralized execution auditing.
- Batch-level lineage.

The current implementation does not include:

- Currency conversion into a common reporting currency.
- Historical KPI snapshots.
- A dedicated Power BI semantic model.
- Dashboard deployment.
- Automated report distribution.
- Forecasting or predictive analytics.

These capabilities may be considered future enhancements.

---

## 10. Final Results

The documented baseline batch demonstrates a functional Reporting data layer built on top of validated CORE tables.

Key results:

- Five reporting views created.
- 219 total view records returned across the five views.
- Eight portfolio KPIs calculated.
- 32 validation rules executed.
- 32 rules passed.
- Zero validation failures.
- Zero execution errors.
- Reporting execution registered in centralized audit.
- CORE-to-REPORTING lineage verified.

The unified lineage test additionally confirmed that the REPORTING stage can participate in the complete six-stage Batch ID dependency chain.

---

## 11. Document Status

**Status:** Updated technical documentation based on the implemented Reporting SQL, verified baseline results, and isolated unified lineage test.

**SQL implementation:** `projects/etl-elt/sql/reporting/build_reporting.sql`

**Validation implementation:** `projects/etl-elt/scripts/transform/validate_reporting.py`

**Audit implementation:** `projects/etl-elt/scripts/common/audit_manager.py`

**Database:** `etl_elt.duckdb`

**Baseline batch:** `42ac3c29-d9f1-4bb3-8cbb-b9c77d6174b3`

**Unified lineage test batch:** `11111111-1111-4111-8111-111111111111`

**Document:** `reporting_and_kpis.md`
