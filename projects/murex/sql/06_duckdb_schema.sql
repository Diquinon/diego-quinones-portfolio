-- 06_duckdb_schema.sql
-- DuckDB schema for the Murex Datamart portfolio project.
-- Creates the CORE schema and its five core tables.

CREATE SCHEMA IF NOT EXISTS core;

-- 1. Counterparties
CREATE TABLE IF NOT EXISTS core.dim_counterparty (
    counterparty_id VARCHAR PRIMARY KEY,
    counterparty_name VARCHAR NOT NULL,
    country_code VARCHAR NOT NULL
);

-- 2. Financial instruments
CREATE TABLE IF NOT EXISTS core.dim_instrument (
    instrument_id VARCHAR PRIMARY KEY,
    product_type VARCHAR NOT NULL,
    instrument_name VARCHAR NOT NULL,
    base_currency VARCHAR NOT NULL,
    quote_currency VARCHAR,
    maturity_date DATE
);

-- 3. Financial trades
CREATE TABLE IF NOT EXISTS core.fact_trade (
    trade_id VARCHAR PRIMARY KEY,
    source_trade_ref VARCHAR UNIQUE,
    trade_date DATE NOT NULL,
    value_date DATE NOT NULL,
    book_code VARCHAR NOT NULL,
    counterparty_id VARCHAR NOT NULL,
    instrument_id VARCHAR NOT NULL,
    buy_sell VARCHAR NOT NULL,
    notional DECIMAL(20,2) NOT NULL,
    currency VARCHAR NOT NULL,
    trade_status VARCHAR NOT NULL,

    FOREIGN KEY (counterparty_id)
        REFERENCES core.dim_counterparty(counterparty_id),

    FOREIGN KEY (instrument_id)
        REFERENCES core.dim_instrument(instrument_id),

    CHECK (buy_sell IN ('BUY', 'SELL')),
    CHECK (notional > 0),
    CHECK (trade_status IN ('ACTIVE', 'CANCELLED', 'MATURED')),
    CHECK (value_date >= trade_date)
);

-- 4. Market prices
CREATE TABLE IF NOT EXISTS core.fact_market_price (
    price_id VARCHAR PRIMARY KEY,
    instrument_id VARCHAR NOT NULL,
    price_date DATE NOT NULL,
    market_price DECIMAL(20,8) NOT NULL,
    price_source VARCHAR NOT NULL,

    FOREIGN KEY (instrument_id)
        REFERENCES core.dim_instrument(instrument_id),

    CHECK (market_price >= 0)
);

-- 5. Cashflows
CREATE TABLE IF NOT EXISTS core.fact_cashflow (
    cashflow_id VARCHAR PRIMARY KEY,
    trade_id VARCHAR NOT NULL,
    due_date DATE NOT NULL,
    currency VARCHAR NOT NULL,
    expected_amount DECIMAL(20,2) NOT NULL,
    settled_amount DECIMAL(20,2),
    settlement_status VARCHAR NOT NULL,

    FOREIGN KEY (trade_id)
        REFERENCES core.fact_trade(trade_id),

    CHECK (
        settlement_status IN
        ('EXPECTED', 'SETTLED', 'PARTIAL', 'CANCELLED')
    )
);
