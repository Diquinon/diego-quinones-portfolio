# Test Cases / Casos de Prueba

## 1. Scope

These test cases document the validation scenarios for the MUREX DataMart portfolio demonstration.

The project uses DuckDB, Python, SQL and synthetic financial data.

> **Important:** This is an independent technical demonstration. It does not reproduce an official MUREX schema or production environment.

## 2. Database Initialization

The current dashboard uses the DuckDB database:

`database/murex_datamart.duckdb`

The DuckDB core table definition is maintained in:

`sql/06_duckdb_schema.sql`

The current Python transformation workflow includes:

- `scripts/03_load_staging.py`
- `scripts/04_validate_staging.py`
- `scripts/05_transform_core.py`
- `scripts/06_transform_core.py`

Reporting and validation logic is maintained in the SQL scripts and reporting views.

**Do not execute the legacy PostgreSQL initialization script `sql/01_schema.sql` as the initialization procedure for the current DuckDB database.** It contains destructive DROP statements and defines a different schema.

## 3. Test Cases

| ID | Test | Expected behaviour |
|---|---|---|
| TC01 | Inspect core tables | Five core tables are available in the DuckDB database |
| TC02 | Load synthetic source data | Source records are loaded into staging and processed into core tables |
| TC03 | Duplicate primary key | Duplicate primary keys are rejected |
| TC04 | Invalid `buy_sell` value | Invalid values are rejected by the CHECK constraint |
| TC05 | Unknown counterparty key | Invalid foreign-key references are rejected |
| TC06 | Trade without a market price | Missing-price conditions can be identified through data-quality reporting |
| TC07 | Cashflow with null settled amount | Reconciliation result is `NOT_SETTLED` |
| TC08 | Cashflow settled within 0.01 tolerance | Reconciliation result is `MATCHED` |
| TC09 | Partial cashflow settlement | Reconciliation result is `PARTIAL_SETTLEMENT` when the settlement status is PARTIAL |
| TC10 | Settlement difference | Reconciliation result is `SETTLEMENT_DIFFERENCE` when the variance exceeds the tolerance and the cashflow is not classified as partial |
| TC11 | Counterparty risk below warning threshold | Risk status is `NORMAL` |
| TC12 | Counterparty risk at or above warning threshold | Risk status is `WARNING` |
| TC13 | Counterparty risk at or above critical threshold | Risk status is `CRITICAL` |
| TC14 | Exposure without a configured limit | Risk status can be classified as `NO_LIMIT` |
| TC15 | Counterparty risk filters | Counterparty, currency and risk-status filters return matching records |

## 4. Reconciliation Logic

The current reconciliation view is:

`core.vw_cashflow_reconciliation`

It calculates:

- Effective settled amount.
- Outstanding amount.
- Settlement variance.
- Reconciliation result.

The reconciliation tolerance is 0.01.

The implemented result classifications are:

| Condition | Reconciliation result |
|---|---|
| Settled amount is NULL | `NOT_SETTLED` |
| Absolute difference is within tolerance | `MATCHED` |
| Settlement status is PARTIAL and the difference exceeds tolerance | `PARTIAL_SETTLEMENT` |
| Other differences exceeding tolerance | `SETTLEMENT_DIFFERENCE` |

## 5. Data Quality Validation

The dashboard includes the reporting view:

`main.vw_data_quality_exceptions`

The current demonstration dataset includes a non-zero settlement variance exception.

The view is used to expose data-quality conditions for operational review.

## 6. Counterparty Risk Validation

The counterparty risk reporting view is:

`core.vw_counterparty_risk`

The demonstration evaluates exposure separately by counterparty and currency.

Risk classifications include:

- `NORMAL`
- `WARNING`
- `CRITICAL`
- `NO_LIMIT`

The configured limits and thresholds are illustrative TEST values, not approved credit limits.

## 7. Dashboard Validation

The following dashboard sections have been visually reviewed:

- Overview.
- Settlement Overview.
- Financial Analytics.
- Counterparty Risk.
- Treasury Risk Alerts.
- Trade Blotter.
- Daily Position.
- Cashflow Reconciliation.
- Reconciliation Summary.
- Data Quality.

The counterparty risk filters have also been functionally checked using a counterparty, currency and risk-status combination.

## 8. Demonstration Dataset

The dashboard validation dataset currently displays:

| Indicator | Result |
|---|---:|
| Trades displayed | 8 |
| Cashflows | 7 |
| Counterparties | 4 |
| Warning-level risk alerts | 3 |
| Critical risk alerts | 0 |
| No-limit alerts | 0 |

These figures describe the synthetic demonstration dataset and are not production metrics.

## 9. Testing Limitations

The test cases describe the current model and validation scenarios.

Not every negative test has been independently executed against the live database. In particular, constraint rejection scenarios and all risk-classification boundary conditions should be considered additional controlled tests before being marked as fully executed.

The project is a technical portfolio demonstration using synthetic data, not a production MUREX implementation.