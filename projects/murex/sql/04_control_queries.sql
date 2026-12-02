-- 04_control_queries.sql
-- Run after schema, seed data and views.

-- A. Row counts by entity
SELECT 'trades' AS entity, COUNT(*) AS row_count FROM fact_trade
UNION ALL SELECT 'counterparties', COUNT(*) FROM dim_counterparty
UNION ALL SELECT 'instruments', COUNT(*) FROM dim_instrument
UNION ALL SELECT 'market_prices', COUNT(*) FROM fact_market_price
UNION ALL SELECT 'cashflows', COUNT(*) FROM fact_cashflow;

-- B. Primary/unique business-key check (should return zero rows)
SELECT source_trade_ref, COUNT(*)
FROM fact_trade
GROUP BY source_trade_ref
HAVING COUNT(*) > 1;

-- C. Referential integrity check (should return zero rows; enforced by FK constraints)
SELECT t.trade_id
FROM fact_trade t
LEFT JOIN dim_counterparty cp ON cp.counterparty_id = t.counterparty_id
LEFT JOIN dim_instrument i ON i.instrument_id = t.instrument_id
WHERE cp.counterparty_id IS NULL OR i.instrument_id IS NULL;

-- D. Reconciliation exceptions
SELECT *
FROM vw_cashflow_reconciliation
WHERE reconciliation_result <> 'MATCHED'
ORDER BY due_date, trade_id;

-- E. Data quality register
SELECT exception_type, COUNT(*) AS exception_count
FROM vw_data_quality_exceptions
GROUP BY exception_type
ORDER BY exception_type;

-- F. Active trades without a market price
SELECT trade_id, instrument_name, trade_status, price_date
FROM vw_trade_enriched
WHERE trade_status = 'ACTIVE' AND price_factor IS NULL;
