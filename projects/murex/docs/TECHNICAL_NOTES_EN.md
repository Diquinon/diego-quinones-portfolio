# Technical notes (EN)

## Purpose
Demonstrate a generic relational DataMart and financial reporting workflow using synthetic records. This is not a replica of the proprietary MUREX data model.

## Processing flow
1. Load counterparty and instrument reference data.
2. Load trades, market prices and cashflows.
3. Validate keys, referential integrity, dates and price availability.
4. Build reporting views.
5. Reconcile expected and settled amounts.
6. Publish exceptions for operational review.

## Controls
- Primary and foreign keys.
- CHECK constraints for status, BUY/SELL and positive notional.
- Unique source trade reference.
- Indexes for common reporting filters.
- Settlement tolerance of 0.01.
- Detection of settlement variances and cashflows linked to cancelled trades.

## Production-readiness questions
A real MUREX implementation requires the approved version-specific data dictionary, physical/logical DataMart model, business definitions, event/status treatment, valuation and sign conventions, cutoff/time-zone rules, extraction schedule, reprocessing controls, lineage and access policies. The demo's table names and calculations must not be assumed to exist in production.
