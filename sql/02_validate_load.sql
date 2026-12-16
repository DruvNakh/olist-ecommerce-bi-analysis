-- 1. Rows per table
SELECT 'customers' AS tbl, COUNT(*) FROM olist.customers
UNION ALL SELECT 'sellers', COUNT(*) FROM olist.sellers
UNION ALL SELECT 'products', COUNT(*) FROM olist.products
UNION ALL SELECT 'orders', COUNT(*) FROM olist.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM olist.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM olist.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM olist.order_reviews;

-- 2. Nulls preserved as NULL (not 0 or empty text)
SELECT COUNT(*) FILTER (WHERE order_approved_at IS NULL)             AS null_approved,
       COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL)  AS null_carrier,
       COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS null_customer
FROM olist.orders;

-- 3. Distinct real customers and leading-zero zip prefixes
SELECT COUNT(DISTINCT customer_unique_id) AS unique_customers,
       COUNT(*) FILTER (WHERE customer_zip_code_prefix LIKE '0%') AS zips_with_leading_zero
FROM olist.customers;

-- 4. Revenue by month, first and last 3 months of the window (compare to benchmark_monthly.csv)
SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(i.price) AS revenue
FROM olist.orders o
JOIN olist.order_items i ON i.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp >= '2017-01-01' AND o.order_purchase_timestamp < '2018-09-01'
GROUP BY 1
ORDER BY 1;