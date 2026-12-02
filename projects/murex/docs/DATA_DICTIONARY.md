# Data dictionary / Diccionario de datos

All values are fictitious. Amounts are illustrative.

## Dimensions

### `dim_counterparty`
| Column | Meaning |
|---|---|
| `counterparty_id` | Synthetic counterparty key |
| `counterparty_name` | Fictitious legal/entity name |
| `counterparty_type` | BANK, CORPORATE or FUND |
| `country_code` | ISO-like two-letter country code |

### `dim_instrument`
| Column | Meaning |
|---|---|
| `instrument_id` | Synthetic instrument key |
| `product_type` | FX_SPOT, FX_FORWARD, FIXED_INCOME, IRS |
| `instrument_name` | Human-readable synthetic instrument |
| `base_currency`, `quote_currency` | Instrument currency descriptors |
| `maturity_date` | Contract maturity, where applicable |

## Facts

### `fact_trade`
One row per synthetic trade. `trade_id` is the internal demo key and `source_trade_ref` is a unique source reference. `notional` is stored as a positive magnitude; `buy_sell` determines the signed amount in reporting.

### `fact_market_price`
One row per instrument and price date. `price_factor` is a simplified synthetic factor used only to demonstrate a reporting join and arithmetic.

### `fact_cashflow`
One row per trade, due date and currency. `expected_amount` is the expected settlement amount; `settled_amount` is nullable until settlement. The sample deliberately includes pending and partial cases.

## Reporting views

| View | Grain | Purpose |
|---|---|---|
| `vw_trade_enriched` | One row per trade | Trade blotter with reference and latest available price |
| `vw_daily_position` | Trade date × book × product × currency | Active-trade position summary |
| `vw_cashflow_reconciliation` | One row per cashflow | Expected vs settled comparison |
| `vw_data_quality_exceptions` | One row per exception | Operational exception register |

## Business rules and caveats

1. BUY = positive signed notional; SELL = negative signed notional.
2. Cancelled trades are excluded from active position totals.
3. Reconciliation tolerance is 0.01 in transaction currency.
4. A missing settlement is treated as pending, not as a zero settlement for business interpretation.
5. The simplified `illustrative_market_value` is not a fair-value, P&L, risk, regulatory or accounting valuation.
6. No FX conversion or cross-currency aggregation is performed.
7. No production MUREX field, table, event, workflow or valuation convention is asserted.
