# MUREX DataMart & Financial Reporting — Demonstration Project

**Portfolio project | Synthetic data | PostgreSQL SQL | ES / EN**

> This is an independent portfolio simulation. It is **not** a MUREX extract, official MUREX schema, or representation of any bank's production environment. All entities, identifiers, counterparties, trades, prices and amounts are fictitious. The model uses generic financial-trade concepts to demonstrate DataMart, SQL, data-quality, reconciliation and reporting skills.

## Project objective

Build a small analytical DataMart that transforms synthetic trading activity into controlled reporting outputs:

1. Trade-level enriched dataset.
2. Daily position and valuation summary by book, product and currency.
3. Cashflow reconciliation control.
4. Data-quality exception register.
5. Management-style reporting queries.

## Architecture

```mermaid
flowchart LR
  A[Trade source<br/>synthetic] --> STG[Staging / validation]
  B[Instrument reference] --> STG
  C[Counterparty reference] --> STG
  D[Market prices] --> STG
  E[Expected cashflows] --> STG
  STG --> CORE[Core DataMart<br/>dimensions + facts]
  CORE --> V1[Trade enriched view]
  CORE --> V2[Daily position report]
  CORE --> V3[Cashflow reconciliation]
  CORE --> V4[Data-quality controls]
  V1 --> BI[BI / reporting layer]
  V2 --> BI
  V3 --> BI
  V4 --> BI
```

## Repository structure

- `sql/01_schema.sql` — relational model and constraints.
- `sql/02_seed_data.sql` — fictitious sample data.
- `sql/03_reporting_views.sql` — analytical views.
- `sql/04_control_queries.sql` — reconciliation and quality checks.
- `sql/05_business_reports.sql` — example reporting queries.
- `data/` — CSV extracts matching the sample data.
- `docs/` — data dictionary, business rules, runbook and bilingual project notes.
- `portfolio/` — copy-ready portfolio card and HTML section snippet.

## Run locally

Requires PostgreSQL 14+.

```bash
createdb murex_demo
psql -d murex_demo -f sql/01_schema.sql
psql -d murex_demo -f sql/02_seed_data.sql
psql -d murex_demo -f sql/03_reporting_views.sql
psql -d murex_demo -f sql/04_control_queries.sql
psql -d murex_demo -f sql/05_business_reports.sql
```

Or run each script in pgAdmin / DBeaver after selecting your demo database.

## Important interpretation notes

- Monetary amounts are illustrative and use each trade's settlement currency.
- `signed_notional` is positive for BUY and negative for SELL in this demo.
- `market_value` is a simplified demonstration calculation: signed notional × market price factor. It is **not** a production valuation methodology.
- Cashflow reconciliation compares expected and settled amounts by trade and currency with a configurable tolerance.
- The data-quality view flags missing references, invalid dates, missing prices and duplicate business keys.
- The project deliberately avoids proprietary MUREX table names, APIs, mappings and calculation rules.

## Suggested interview walkthrough

1. Explain why reference data, trades, market data and cashflows are separated.
2. Show how the enriched view brings reporting attributes together.
3. Explain sign conventions and the limitations of the simplified valuation.
4. Demonstrate cashflow reconciliation and quality exceptions.
5. Describe how the same controls would be mapped to an approved source-to-target design in a real MUREX environment, subject to the institution's data dictionary and business rules.

## English

This portfolio simulation demonstrates a generic financial DataMart using synthetic trade, reference, market-price and cashflow data. It covers SQL modelling, reporting views, reconciliation and data-quality controls. It does not reproduce a real MUREX schema or production valuation methodology.
