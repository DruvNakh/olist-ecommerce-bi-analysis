--Script A:

CREATE OR REPLACE VIEW olist.vw_dim_date AS
SELECT d::date                          AS date_key,
       EXTRACT(YEAR    FROM d)::int     AS year,
       EXTRACT(QUARTER FROM d)::int     AS quarter,
       EXTRACT(MONTH   FROM d)::int     AS month_num,
       TO_CHAR(d, 'Mon')                AS month_name,
       TO_CHAR(d, 'YYYY-MM')            AS year_month,
       DATE_TRUNC('month', d)::date     AS month_start,
       (d >= '2017-01-01' AND d < '2018-09-01') AS in_trend_window
FROM generate_series('2016-01-01'::timestamp, '2018-12-31'::timestamp, interval '1 day') AS d;

CREATE OR REPLACE VIEW olist.vw_dim_customer AS
SELECT customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state
FROM olist.customers;

CREATE OR REPLACE VIEW olist.vw_dim_product AS
SELECT product_id,
       product_category_name_english AS category,
       product_photos_qty,
       product_weight_g
FROM olist.products;

CREATE OR REPLACE VIEW olist.vw_dim_seller AS
SELECT seller_id,
       'S-' || LEFT(seller_id, 8) AS seller_label,
       seller_city,
       seller_state
FROM olist.sellers;

CREATE OR REPLACE VIEW olist.vw_fact_order_items AS
SELECT i.order_id,
       i.order_item_id,
       i.product_id,
       i.seller_id,
       o.customer_id,
       o.order_purchase_timestamp::date AS purchase_date,
       i.price,
       i.freight_value,
       ROUND((EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400)::numeric, 4) AS delivery_days,
       (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS days_late,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date THEN 1
            ELSE 0 END AS is_late,
       r.review_score
FROM olist.order_items i
JOIN olist.orders o ON o.order_id = i.order_id
LEFT JOIN olist.order_reviews r ON r.order_id = i.order_id
WHERE o.order_status = 'delivered';

CREATE OR REPLACE VIEW olist.vw_fact_payments AS
SELECT p.order_id,
       p.payment_sequential,
       o.customer_id,
       o.order_purchase_timestamp::date AS purchase_date,
       p.payment_type,
       p.payment_installments,
       p.payment_value
FROM olist.order_payments p
JOIN olist.orders o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered';

--Script B: validation

-- B1. Rows per view
SELECT 'dim_date' AS view, COUNT(*) AS n FROM olist.vw_dim_date
UNION ALL SELECT 'dim_customer', COUNT(*) FROM olist.vw_dim_customer
UNION ALL SELECT 'dim_product', COUNT(*) FROM olist.vw_dim_product
UNION ALL SELECT 'dim_seller', COUNT(*) FROM olist.vw_dim_seller
UNION ALL SELECT 'fact_order_items', COUNT(*) FROM olist.vw_fact_order_items
UNION ALL SELECT 'fact_payments', COUNT(*) FROM olist.vw_fact_payments;

-- B2. Item fact totals
SELECT COUNT(DISTINCT order_id)                                   AS orders,
       ROUND(SUM(price), 2)                                       AS revenue,
       ROUND(SUM(freight_value), 2)                               AS freight,
       COUNT(DISTINCT order_id) FILTER (WHERE is_late IS NOT NULL) AS orders_with_delivery,
       COUNT(DISTINCT order_id) FILTER (WHERE is_late = 1)        AS late_orders,
       COUNT(DISTINCT order_id) FILTER (WHERE review_score IS NOT NULL) AS orders_with_review
FROM olist.vw_fact_order_items;

-- B3. Order-level averages (one row per order)
SELECT ROUND(AVG(delivery_days)::numeric, 2) AS avg_delivery_days,
       ROUND(AVG(review_score)::numeric, 3)  AS avg_review_score
FROM (SELECT DISTINCT order_id, delivery_days, review_score
      FROM olist.vw_fact_order_items) x;

-- B4. Payment fact totals
SELECT COUNT(DISTINCT order_id) AS orders, ROUND(SUM(payment_value), 2) AS payment_value
FROM olist.vw_fact_payments;

-- B5. Orphan and uniqueness checks (all must be 0)
SELECT
  (SELECT COUNT(*) FROM olist.vw_fact_order_items f
     LEFT JOIN olist.vw_dim_date d ON d.date_key = f.purchase_date WHERE d.date_key IS NULL) AS items_without_date,
  (SELECT COUNT(*) FROM olist.vw_fact_payments f
     LEFT JOIN olist.vw_dim_date d ON d.date_key = f.purchase_date WHERE d.date_key IS NULL) AS payments_without_date,
  (SELECT COUNT(*) - COUNT(DISTINCT seller_label) FROM olist.vw_dim_seller)                 AS duplicate_seller_labels;