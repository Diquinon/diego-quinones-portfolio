# MUREX DataMart & Financial Reporting — Demonstration Project

**Portfolio project | Synthetic data | DuckDB | Python | Flask | SQL | JavaScript | Chart.js | ES / EN**

> **Scope disclaimer:** This is an independent technical portfolio demonstration using synthetic data. It is not a MUREX extract, official MUREX schema, or representation of any bank's production environment. All entities, identifiers, counterparties, trades, prices, limits and amounts are fictitious. The model uses generic financial-trade concepts to demonstrate DataMart, SQL, data quality, reconciliation, risk monitoring and reporting capabilities.

---

## 1. Project Objective

Build a financial analytical DataMart that transforms synthetic trading activity into structured reporting outputs and interactive dashboards.

The project demonstrates:

1. Trade-level enriched reporting.
2. Daily position and illustrative valuation analysis.
3. Cashflow reconciliation controls.
4. Data-quality exception monitoring.
5. Counterparty exposure and credit-limit monitoring.
6. Financial reporting dashboards and visual analytics.

## 2. Technology Stack

| Layer | Technology |
|---|---|
| Data storage | DuckDB |
| Data processing | Python |
| Backend / API | Flask |
| Data transformation | SQL |
| Frontend | HTML, CSS, JavaScript |
| Data visualization | Chart.js |
| Source data | Synthetic CSV files |

## 3. Solution Architecture

The solution follows a layered analytical workflow:

```mermaid
flowchart TD
    A[Trades CSV] --> STG[Staging / Validation]
    B[Instruments CSV] --> STG
    C[Counterparties CSV] --> STG
    D[Market Prices CSV] --> STG
    E[Cashflows CSV] --> STG

    STG --> CORE[DuckDB DataMart]

    CORE --> V1[Trade Enriched]
    CORE --> V2[Daily Position]
    CORE --> V3[Cashflow Reconciliation]
    CORE --> V4[Data Quality]
    CORE --> V5[Counterparty Exposure]
    CORE --> V6[Counterparty Risk]

    V1 --> API[Flask Reporting API]
    V2 --> API
    V3 --> API
    V4 --> API
    V5 --> API
    V6 --> API

    API --> UI[Financial Reporting Dashboard]
    UI --> CHARTS[Chart.js Visualizations]
```

### Processing layers

1. **Source data:** synthetic CSV files containing trades, instruments, counterparties, market prices and cashflows.
2. **Staging:** source-data loading and validation.
3. **Core DataMart:** structured financial dimensions and fact tables in DuckDB.
4. **Reporting:** SQL views for operational and analytical reporting.
5. **Presentation:** Flask API and interactive dashboard.

## 4. Repository Structure

```text
projects/murex/
│
├── dashboard/
│   ├── templates/
│   │   └── index.html
│   ├── static/
│   │   ├── css/
│   │   │   └── dashboard.css
│   │   └── js/
│   │       └── dashboard.js
│   └── app.py
│
├── data/
├── database/
│   └── murex_datamart.duckdb
│
├── docs/
│   ├── DATA_DICTIONARY.md
│   ├── INSTALL_IN_EXISTING_PORTFOLIO.md
│   ├── OPERATING_GUIDE_ES.md
│   ├── TECHNICAL_NOTES_EN.md
│   └── TEST_CASES.md
│
├── portfolio/
│   ├── assets/
│   │   ├── dashboard-overview.webp
│   │   ├── counterparty-risk.webp
│   │   └── cashflow-reconciliation.webp
│   ├── murex-project.html
│   ├── PORTFOLIO_CARD_ES_EN.md
│   └── website-section-snippet.html
│
├── reports/
├── scripts/
├── sql/
│
├── .venv/
└── README.md
```

The database file is used by the local dashboard. The virtual environment is local and should not be committed to the public repository.

## 5. Reporting Capabilities

### 5.1 Overview

- Total cashflows.
- Matched cashflows.
- Partial settlements.
- Pending cashflows.
- Settlement status distribution.

### 5.2 Financial Analytics

- Settlement distribution.
- Daily position analysis.
- Cashflow analysis.
- Counterparty exposure analysis.

### 5.3 Counterparty Risk

- Counterparty exposure by currency.
- Approved credit-limit monitoring.
- Limit utilization percentage.
- Available credit limit.
- Normal, Warning, Critical and No Limit classifications.
- Treasury Risk Alerts.
- Counterparty, currency and risk-status filters.

### 5.4 Operational Reports

- Trade Blotter.
- Daily Position.
- Cashflow Reconciliation.
- Reconciliation Summary.
- Data Quality.

## 6. Database and SQL Components

The DuckDB DataMart contains five core tables:

- `core.dim_counterparty`
- `core.dim_instrument`
- `core.fact_trade`
- `core.fact_market_price`
- `core.fact_cashflow`

Counterparty risk limits are stored separately in:

- `core.counterparty_risk_limits`

### Main reporting views

| Schema | View | Purpose |
|---|---|---|
| `main` | `vw_trade_enriched` | Enriched trade reporting |
| `main` | `vw_daily_position` | Daily position analysis |
| `main` | `vw_data_quality_exceptions` | Data-quality exceptions |
| `main` | `vw_counterparty_exposure` | Counterparty exposure |
| `main` | `vw_cashflow_reconciliation` | Cashflow reconciliation |
| `core` | `vw_cashflow_reconciliation` | Detailed reconciliation with counterparty and instrument information |
| `core` | `vw_reconciliation_summary` | Aggregated reconciliation results |
| `core` | `vw_reconciliation_kpis` | Reconciliation indicators |
| `core` | `vw_counterparty_risk` | Exposure, limits and risk classification |

### Reconciliation controls

The reconciliation logic compares expected cashflow amounts against settled amounts.

The demonstration includes:

- Matched cashflows.
- Partial settlements.
- Pending settlements.
- Settlement differences.
- A reconciliation tolerance of 0.01.

### Counterparty risk controls

The risk model monitors exposure and approved illustrative limits separately by counterparty and currency.

It calculates:

- Exposure amount.
- Approved limit.
- Limit utilization percentage.
- Available limit.
- Risk classification.

**Important:** TEST limits and warning thresholds are demonstrative values. They are not approved credit limits or production risk parameters.

## 7. Run Locally

### Requirements

- Windows.
- Python.
- PowerShell.
- Project virtual environment.
- Existing DuckDB database.

### Start the application

Open PowerShell at the repository root.

Activate the virtual environment:

```powershell
.\projects\murex\.venv\Scripts\Activate.ps1
```

Start the Flask application:

```powershell
python .\projects\murex\dashboard\app.py
```

Open the dashboard in a browser:

http://127.0.0.1:5000/

The Flask application connects to DuckDB in read-only mode for dashboard reporting.

### API Endpoints

| Endpoint | Description |
|---|---|
| `/api/health` | Database connection status |
| `/api/dashboard` | Dashboard reporting data |
| `/api/report/trade_blotter` | Trade reporting |
| `/api/report/daily_position` | Daily positions |
| `/api/report/cashflow_reconciliation` | Cashflow reconciliation |
| `/api/report/reconciliation_summary` | Reconciliation summary |
| `/api/report/data_quality` | Data-quality exceptions |
| `/api/report/counterparty_exposure` | Counterparty exposure |
| `/api/report/counterparty_risk` | Counterparty risk |

## 8. Demonstration Results

The dashboard was validated using the current synthetic dataset.

| Indicator | Demonstration result |
|---|---:|
| Cashflows | 7 |
| Counterparties | 4 |
| Warning-level risk alerts | 3 |
| Critical risk alerts | 0 |
| No-limit alerts | 0 |

These figures describe the demonstration dataset only. They are not production performance indicators.

## 9. Data Interpretation and Limitations

- All entities and financial amounts are synthetic.
- Monetary values are illustrative and use their corresponding settlement currency.
- Market valuation is simplified for demonstration purposes and is not a production valuation methodology.
- Counterparty exposure and credit limits are monitored separately by currency.
- The warning threshold is provisional and configured for demonstration.
- The project does not reproduce proprietary MUREX tables, APIs, mappings or calculation rules.
- The local dashboard consumes an existing DuckDB database; it does not perform production MUREX integration.

## 10. Suggested Interview Walkthrough

1. Explain the synthetic source data and staging process.
2. Describe the transformation from staging to the analytical DataMart.
3. Demonstrate the enriched trade reporting view.
4. Explain daily position and illustrative market-value reporting.
5. Demonstrate cashflow reconciliation and data-quality controls.
6. Present counterparty exposure and credit-limit monitoring.
7. Explain how the dashboard consumes the Flask reporting API.
8. Discuss how this generic model could be mapped to an approved MUREX source-to-target design in a real financial institution.

## 11. Project Status

The local Flask dashboard is operational. Its main reporting sections, counterparty risk analysis, filters and portfolio demonstration page have been visually reviewed using synthetic data.

The project is intended as a professional technical portfolio demonstration.

---

## English Summary

This independent portfolio project demonstrates a generic financial DataMart using synthetic trading, reference, market-price and cashflow data.

It combines DuckDB, SQL, Python, Flask and JavaScript to provide trade reporting, daily positions, cashflow reconciliation, data-quality controls and counterparty risk monitoring.

It does not reproduce a real MUREX schema, production integration or production valuation methodology.