# DAX Measures and Model Notes

Power BI file: `powerbi/olist_dashboard.pbix`. Amounts are in Brazilian reais (R$).
Scope: delivered orders only (both fact views are filtered in PostgreSQL).

## Model

| Table | Type | Grain (1 row =) | Rows |
|---|---|---|---|
| `fact_order_items` | Fact | one delivered order item | 110,197 |
| `fact_payments` | Fact | one payment record of a delivered order | 100,756 |
| `dim_date` | Dimension | one calendar day (2016-2018) | 1,096 |
| `dim_customer` | Dimension | one `customer_id` (carries `customer_unique_id`) | 99,441 |
| `dim_product` | Dimension | one product | 32,951 |
| `dim_seller` | Dimension | one seller | 3,095 |
| `Order Buckets` | Helper | one bucket label (1, 2, 3, 4+), no relationships | 4 |
| `_Measures` | Measures only | - | - |

**Relationships (6, all many-to-one, single direction, dimension to fact):**
`dim_date` to both facts (`purchase_date`), `dim_customer` to both facts (`customer_id`),
`dim_product` to `fact_order_items`, `dim_seller` to `fact_order_items`.
There is no relationship between the two fact tables, so a payment is never multiplied by item rows.

## Measures and benchmarks (no filters)

| Measure | Benchmark (Python / SQL) |
|---|---|
| Revenue | 13,221,498.11 |
| Freight | 2,198,275.64 |
| Orders | 96,478 |
| AOV | 137.04 |
| Freight % of Revenue | 16.63% |
| Payment Value | 15,422,461.77 |
| Orders With Delivery | 96,470 |
| Late Orders | 6,534 |
| Late Delivery % | 6.77% |
| Avg Delivery Days | 12.56 |
| Avg Review Score | 4.156 |
| Unique Customers | 93,358 |
| Repeat Customers | 2,801 |
| Repeat Rate % | 3.00% |
| Repeat Revenue % | 5.51% |
| Revenue per Customer | 141.62 |

## DAX

### Core
```dax
Revenue = SUM ( fact_order_items[price] )

Freight = SUM ( fact_order_items[freight_value] )

Orders = DISTINCTCOUNT ( fact_order_items[order_id] )

AOV = DIVIDE ( [Revenue], [Orders] )

Freight % of Revenue = DIVIDE ( [Freight], [Revenue] )

Payment Value = SUM ( fact_payments[payment_value] )

Avg Installments = AVERAGE ( fact_payments[payment_installments] )
```

### Trend and share
```dax
Revenue MoM % =
VAR _cur  = [Revenue]
VAR _prev = CALCULATE ( [Revenue], DATEADD ( dim_date[date_key], -1, MONTH ) )
RETURN DIVIDE ( _cur - _prev, _prev )

Revenue Share % =
DIVIDE ( [Revenue], CALCULATE ( [Revenue], REMOVEFILTERS ( dim_product[category] ) ) )

Revenue Share of State % =
DIVIDE ( [Revenue], CALCULATE ( [Revenue], REMOVEFILTERS ( dim_customer[customer_state] ) ) )

Payment Share % =
DIVIDE ( [Payment Value], CALCULATE ( [Payment Value], REMOVEFILTERS ( fact_payments[payment_type] ) ) )
```

### Delivery and reviews (counted once per order)
```dax
Orders With Delivery =
CALCULATE ( [Orders], FILTER ( fact_order_items, NOT ISBLANK ( fact_order_items[is_late] ) ) )

Late Orders = CALCULATE ( [Orders], fact_order_items[is_late] = 1 )

Late Delivery % = DIVIDE ( [Late Orders], [Orders With Delivery] )

Avg Delivery Days =
AVERAGEX ( VALUES ( fact_order_items[order_id] ), CALCULATE ( MAX ( fact_order_items[delivery_days] ) ) )

Avg Review Score =
AVERAGEX ( VALUES ( fact_order_items[order_id] ), CALCULATE ( MAX ( fact_order_items[review_score] ) ) )

One-Star % of Reviewed =
VAR _reviewed =
    CALCULATE ( [Orders], FILTER ( fact_order_items, NOT ISBLANK ( fact_order_items[review_score] ) ) )
VAR _one = CALCULATE ( [Orders], fact_order_items[review_score] = 1 )
RETURN DIVIDE ( _one, _reviewed )
```

Calculated column on `fact_order_items`:
```dax
Delay Bucket =
SWITCH (
    TRUE (),
    ISBLANK ( fact_order_items[days_late] ), "5: No delivery date",
    fact_order_items[days_late] <= 0, "1: On time / early",
    fact_order_items[days_late] <= 3, "2: 1-3 days late",
    fact_order_items[days_late] <= 7, "3: 4-7 days late",
    "4: 8+ days late"
)
```

### Customers (identified by `customer_unique_id`)
```dax
Unique Customers =
COUNTROWS (
    FILTER ( VALUES ( dim_customer[customer_unique_id] ), CALCULATE ( [Orders] ) > 0 )
)

Repeat Customers =
COUNTROWS (
    FILTER ( VALUES ( dim_customer[customer_unique_id] ), CALCULATE ( [Orders] ) >= 2 )
)

Repeat Rate % = DIVIDE ( [Repeat Customers], [Unique Customers] )

Repeat Revenue % =
VAR _rep = FILTER ( VALUES ( dim_customer[customer_unique_id] ), CALCULATE ( [Orders] ) >= 2 )
RETURN DIVIDE ( CALCULATE ( [Revenue], _rep ), [Revenue] )

Revenue per Customer = DIVIDE ( [Revenue], [Unique Customers] )

Customers by Order Bucket =
VAR _min = MIN ( 'Order Buckets'[Min] )
VAR _max = MAX ( 'Order Buckets'[Max] )
RETURN
    COUNTROWS (
        FILTER (
            VALUES ( dim_customer[customer_unique_id] ),
            VAR n = CALCULATE ( [Orders] )
            RETURN n >= _min && n <= _max
        )
    )
```

Helper table:
```dax
Order Buckets =
DATATABLE (
    "Bucket", STRING, "Min", INTEGER, "Max", INTEGER,
    { { "1", 1, 1 }, { "2", 2, 2 }, { "3", 3, 3 }, { "4+", 4, 999 } }
)
```

## Modelling decisions and pitfalls found

- **Orders use DISTINCTCOUNT.** About 10% of orders have several items, so counting rows would over-count orders.
- **Order-level attributes** (delivery days, late flag, review score) repeat on every item row. Averages are taken per order with `AVERAGEX` over distinct order IDs, so multi-item orders are not over-weighted.
- **ISBLANK, not `<> BLANK()`.** In DAX, `0 = BLANK()` is TRUE, so a blank test would silently drop on-time orders (`is_late = 0`).
- **Unique Customers bug.** A first version used `DISTINCTCOUNT` with `CROSSFILTER`. It returned 96,096 (all customers, including those with no delivered order) instead of 93,358, which also made Repeat Rate % show 2.91%. It was replaced with the `CALCULATE ( [Orders] ) > 0` version above and re-verified.
- **Payments are not revenue.** `fact_payments` is never combined with item measures. Payment value includes payments on orders with no items.
- **Total rows.** For distinct-count and per-order average measures, the Total row is not the sum or average of the rows above it. An order with items from two sellers is counted in each seller's row but once in the total.
- **Year slicer and repeat customers.** With a year selected, "repeat" means 2 or more orders inside that year. Quote the repeat rate from the unfiltered view.
