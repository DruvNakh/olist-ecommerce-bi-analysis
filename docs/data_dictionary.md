# Olist Data Dictionary

Source: Olist Brazilian E-Commerce Public Dataset (Kaggle). Raw files are in `data/raw/` and are never edited.
Cleaned files are in `data/cleaned/`; the PostgreSQL database `olist_bi` (schema `olist`) is loaded from the cleaned files.
Amounts are in Brazilian reais (R$). Orders span 2016-09-04 to 2018-10-17.

## Tables, grain and keys

| Table | Grain (1 row =) | Key | Raw rows | Cleaned / DB rows |
|---|---|---|---|---|
| customers | one `customer_id` (a new id for every order) | customer_id | 99,441 | 99,441 |
| orders | one order | order_id | 99,441 | 99,441 |
| order_items | one item within an order | (order_id, order_item_id) | 112,650 | 112,650 |
| order_payments | one payment record within an order | (order_id, payment_sequential) | 103,886 | 103,886 |
| order_reviews | one review | (review_id, order_id) is unique; cleaned data keeps **one review per order**, so order_id is the key | 99,224 | 98,673 |
| products | one product | product_id | 32,951 | 32,951 |
| sellers | one seller | seller_id | 3,095 | 3,095 |
| geolocation | one lat/lng sample for a zip prefix (many rows per zip) | none | 1,000,163 | not loaded |
| category_translation | one category | product_category_name | 71 | merged into products |

## Columns

- **customers**: customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state
- **orders**: order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date
- **order_items**: order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value
- **order_payments**: order_id, payment_sequential, payment_type, payment_installments, payment_value
- **order_reviews**: review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp
- **products** (cleaned, 10 columns): product_id, product_category_name, product_name_length, product_description_length, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm, product_category_name_english
- **sellers**: seller_id, seller_zip_code_prefix, seller_city, seller_state
- **geolocation** (raw only): geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state
- **category_translation** (raw only): product_category_name, product_category_name_english

## Relationships

- orders.customer_id -> customers.customer_id
- order_items.order_id -> orders.order_id
- order_items.product_id -> products.product_id
- order_items.seller_id -> sellers.seller_id
- order_payments.order_id -> orders.order_id
- order_reviews.order_id -> orders.order_id
- products.product_category_name -> category_translation.product_category_name
- customers / sellers zip prefix -> geolocation zip prefix (many-to-many; never join directly)

All main foreign keys have 0 orphans (checked in Python and enforced in PostgreSQL).

## PostgreSQL types (schema `olist`)

| Kind | Type |
|---|---|
| IDs | VARCHAR(32) |
| Zip prefixes | CHAR(5) (leading zeros kept; 23,995 customer zips start with 0) |
| State | CHAR(2) |
| Money (price, freight_value, payment_value) | NUMERIC(10,2) |
| Timestamps | TIMESTAMP |
| Review score | SMALLINT, CHECK 1 to 5 |
| order_status | TEXT, CHECK in (created, approved, invoiced, processing, shipped, delivered, unavailable, canceled) |

## Order status (all orders)

| Status | Orders |
|---|---|
| delivered | 96,478 |
| shipped | 1,107 |
| canceled | 625 |
| unavailable | 609 |
| invoiced | 314 |
| processing | 301 |
| created | 5 |
| approved | 2 |

## Key warnings

- **customer_id is unique per order.** `customer_unique_id` identifies the real person (96,096 unique across all orders; 93,358 among delivered orders with items). Repeat-customer analysis must use customer_unique_id.
- **Different grains.** price and freight_value are item-level; payment_value is payment-level. Never join items to payments in the same aggregation. Joining them inflated the price sum by 4.54% (112,650 rows became 117,601).
- **One order can have several items, several payments and (in the raw data) several reviews.** Aggregate each table to one row per order before joining.
- **review_id is NOT unique.** The raw file has 99,224 rows but 98,410 distinct review_id values (814 repeats). 547 orders have more than one review row. The pair (review_id, order_id) never repeats. The cleaned data keeps the latest review per order (by review_answer_timestamp).
- **Orders without related rows:** 775 orders have no items (603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped); 1 delivered order has no payment record; 768 orders have no review.
- **Missing dates:** 160 orders have no approval date, 1,783 no carrier date, 2,965 no customer delivery date. 8 delivered orders have no delivery date.
- **Products:** 610 have no category (set to 'unknown'). 2 categories had no translation and were added manually.
- **Misspelled source columns** `product_name_lenght` and `product_description_lenght` are renamed to `..._length` in the cleaned data.

## Power BI views (delivered orders only)

| View | Grain | Rows |
|---|---|---|
| vw_dim_date | one day, 2016-01-01 to 2018-12-31 | 1,096 |
| vw_dim_customer | one customer_id | 99,441 |
| vw_dim_product | one product (category in English) | 32,951 |
| vw_dim_seller | one seller (`S-` plus the first 8 characters of seller_id as label) | 3,095 |
| vw_fact_order_items | one delivered order item, with order-level delivery and review attributes repeated on each item row | 110,197 |
| vw_fact_payments | one payment record of a delivered order | 100,756 |
