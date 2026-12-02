-- 05_business_reports.sql
-- Example outputs for a portfolio / finance reporting layer.

-- 1. Trade blotter
SELECT trade_id, trade_date, value_date, book_code, counterparty_name,
       product_type, instrument_name, buy_sell, notional, currency,
       trade_status, illustrative_market_value
FROM vw_trade_enriched
ORDER BY trade_date, book_code, trade_id;

-- 2. Daily position summary
SELECT *
FROM vw_daily_position
ORDER BY trade_date, book_code, product_type, currency;

-- 3. Cashflow settlement status
SELECT book_code, due_date, currency, settlement_status,
       COUNT(*) AS cashflow_count,
       SUM(expected_amount) AS expected_total,
       SUM(COALESCE(settled_amount,0)) AS settled_total,
       SUM(settlement_variance) AS total_variance
FROM vw_cashflow_reconciliation
GROUP BY book_code, due_date, currency, settlement_status
ORDER BY due_date, book_code;

-- 4. Counterparty exposure proxy (not regulatory exposure)
SELECT counterparty_name, counterparty_country, currency,
       SUM(signed_notional) AS net_signed_notional,
       SUM(illustrative_market_value) AS illustrative_market_value
FROM vw_trade_enriched
WHERE trade_status = 'ACTIVE'
GROUP BY counterparty_name, counterparty_country, currency
ORDER BY counterparty_name, currency;

-- 5. Quality exceptions for operational follow-up
SELECT exception_type, business_key, exception_detail
FROM vw_data_quality_exceptions
ORDER BY exception_type, business_key;
