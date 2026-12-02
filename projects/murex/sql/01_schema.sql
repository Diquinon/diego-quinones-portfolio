-- 01_schema.sql
-- PostgreSQL 14+ | Synthetic portfolio demonstration only.

DROP VIEW IF EXISTS vw_data_quality_exceptions CASCADE;
DROP VIEW IF EXISTS vw_cashflow_reconciliation CASCADE;
DROP VIEW IF EXISTS vw_daily_position CASCADE;
DROP VIEW IF EXISTS vw_trade_enriched CASCADE;

DROP TABLE IF EXISTS fact_cashflow CASCADE;
DROP TABLE IF EXISTS fact_market_price CASCADE;
DROP TABLE IF EXISTS fact_trade CASCADE;
DROP TABLE IF EXISTS dim_instrument CASCADE;
DROP TABLE IF EXISTS dim_counterparty CASCADE;

CREATE TABLE dim_counterparty (
    counterparty_id  VARCHAR(12) PRIMARY KEY,
    counterparty_name VARCHAR(100) NOT NULL,
    counterparty_type VARCHAR(20) NOT NULL CHECK (counterparty_type IN ('BANK','CORPORATE','FUND')),
    country_code CHAR(2) NOT NULL
);

CREATE TABLE dim_instrument (
    instrument_id VARCHAR(12) PRIMARY KEY,
    product_type VARCHAR(30) NOT NULL,
    instrument_name VARCHAR(100) NOT NULL,
    base_currency CHAR(3) NOT NULL,
    quote_currency CHAR(3),
    maturity_date DATE
);

CREATE TABLE fact_trade (
    trade_id VARCHAR(16) PRIMARY KEY,
    source_trade_ref VARCHAR(24) NOT NULL UNIQUE,
    trade_date DATE NOT NULL,
    value_date DATE NOT NULL,
    book_code VARCHAR(20) NOT NULL,
    counterparty_id VARCHAR(12) NOT NULL REFERENCES dim_counterparty(counterparty_id),
    instrument_id VARCHAR(12) NOT NULL REFERENCES dim_instrument(instrument_id),
    buy_sell CHAR(4) NOT NULL CHECK (buy_sell IN ('BUY','SELL')),
    notional NUMERIC(20,2) NOT NULL CHECK (notional > 0),
    currency CHAR(3) NOT NULL,
    trade_status VARCHAR(16) NOT NULL CHECK (trade_status IN ('ACTIVE','CANCELLED','MATURED')),
    load_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (value_date >= trade_date)
);

CREATE TABLE fact_market_price (
    price_date DATE NOT NULL,
    instrument_id VARCHAR(12) NOT NULL REFERENCES dim_instrument(instrument_id),
    price_factor NUMERIC(18,8) NOT NULL CHECK (price_factor > 0),
    price_source VARCHAR(30) NOT NULL,
    PRIMARY KEY (price_date, instrument_id)
);

CREATE TABLE fact_cashflow (
    cashflow_id VARCHAR(16) PRIMARY KEY,
    trade_id VARCHAR(16) NOT NULL REFERENCES fact_trade(trade_id),
    due_date DATE NOT NULL,
    currency CHAR(3) NOT NULL,
    expected_amount NUMERIC(20,2) NOT NULL,
    settled_amount NUMERIC(20,2),
    settlement_status VARCHAR(16) NOT NULL CHECK (settlement_status IN ('EXPECTED','SETTLED','PARTIAL','FAILED')),
    UNIQUE (trade_id, due_date, currency)
);

CREATE INDEX ix_trade_date_book ON fact_trade(trade_date, book_code);
CREATE INDEX ix_trade_counterparty ON fact_trade(counterparty_id);
CREATE INDEX ix_cashflow_due_status ON fact_cashflow(due_date, settlement_status);
