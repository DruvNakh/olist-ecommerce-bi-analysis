-- =====================================================================
-- Q5: Orders per customer distribution
-- Question: How many customers buy once vs repeatedly?
-- Benchmark: 93,358 customers | 2+ orders = 2,801 (3.00%) | 1 order 90,557, 2 orders 2,573, 3 orders 181
-- =====================================================================
WITH cust AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders
    FROM olist.orders o
    JOIN olist.customers   c ON c.customer_id = o.customer_id
    JOIN olist.order_items i ON i.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT LEAST(orders, 4)                                   AS orders_bucket,   -- 4 = 4 or more
       COUNT(*)                                           AS customers,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM cust
GROUP BY 1
ORDER BY 1;

-- =====================================================================
-- Q6: Revenue from repeat vs one-time customers
-- Question: How much revenue do repeat customers bring?
-- Benchmark: repeat customers = 5.51% of revenue
-- =====================================================================
WITH order_totals AS (
    SELECT o.order_id, o.customer_id, SUM(i.price) AS price
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, o.customer_id
),
cust AS (
    SELECT c.customer_unique_id,
           COUNT(*)      AS orders,
           SUM(t.price)  AS revenue
    FROM order_totals t
    JOIN olist.customers c ON c.customer_id = t.customer_id
    GROUP BY c.customer_unique_id
)
SELECT CASE WHEN orders >= 2 THEN 'repeat (2+ orders)' ELSE 'one-time' END AS segment,
       COUNT(*)                                                    AS customers,
       ROUND(SUM(revenue), 2)                                      AS revenue,
       ROUND(SUM(revenue) * 100.0 / SUM(SUM(revenue)) OVER (), 2)  AS revenue_share_pct,
       ROUND(SUM(revenue) / SUM(orders), 2)                        AS aov,
       ROUND(SUM(revenue) / COUNT(*), 2)                           AS revenue_per_customer
FROM cust
GROUP BY 1
ORDER BY 1 DESC;

-- =====================================================================
-- Q7: First order vs later orders of repeat customers
-- Question: Do repeat customers spend differently on later orders, and how long until they return?
-- Uses ROW_NUMBER and LAG. No Python benchmark; the segment counts are the check.
-- Check: sum of order counts (all rows) = number of orders from repeat customers
--        = 2,573*2 + 181*3 + 28*4 + 9*5 + 5*6 + ... (the exact total comes from the output)
-- =====================================================================
WITH order_totals AS (
    SELECT o.order_id, o.customer_id, o.order_purchase_timestamp AS purchased_at,
           SUM(i.price) AS price
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, o.customer_id, o.order_purchase_timestamp
),
seq AS (
    SELECT c.customer_unique_id, t.order_id, t.price, t.purchased_at,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY t.purchased_at, t.order_id) AS order_no,
           COUNT(*)     OVER (PARTITION BY c.customer_unique_id)                                    AS total_orders,
           LAG(t.purchased_at) OVER (PARTITION BY c.customer_unique_id ORDER BY t.purchased_at, t.order_id) AS prev_at
    FROM order_totals t
    JOIN olist.customers c ON c.customer_id = t.customer_id
)
SELECT CASE WHEN order_no = 1 THEN '1st order' ELSE 'later order' END AS order_type,
       COUNT(*)                                                       AS orders,
       ROUND(AVG(price), 2)                                           AS avg_order_value,
       ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY price))::numeric, 2) AS median_order_value,
       ROUND(AVG(EXTRACT(EPOCH FROM (purchased_at - prev_at)) / 86400)::numeric, 1) AS avg_days_since_prev
FROM seq
WHERE total_orders >= 2
GROUP BY 1
ORDER BY 1 DESC;

-- =====================================================================
-- Q8: Customer value segments (quartiles) and top customers
-- Question: How concentrated is spend among customers?
-- Benchmark: total revenue across quartiles = 13,221,498.11; customers = 93,358
-- Note: NTILE splits by customer COUNT (equal-sized groups), not by revenue.
-- =====================================================================
WITH order_totals AS (
    SELECT o.order_id, o.customer_id, SUM(i.price) AS price
    FROM olist.orders o
    JOIN olist.order_items i ON i.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, o.customer_id
),
cust AS (
    SELECT c.customer_unique_id, COUNT(*) AS orders, SUM(t.price) AS revenue
    FROM order_totals t
    JOIN olist.customers c ON c.customer_id = t.customer_id
    GROUP BY c.customer_unique_id
),
ranked AS (
    SELECT *, NTILE(4) OVER (ORDER BY revenue DESC, customer_unique_id) AS quartile
    FROM cust
)
SELECT quartile,
       COUNT(*)                                                    AS customers,
       ROUND(MIN(revenue), 2)                                      AS min_spend,
       ROUND(MAX(revenue), 2)                                      AS max_spend,
       ROUND(SUM(revenue), 2)                                      AS revenue,
       ROUND(SUM(revenue) * 100.0 / SUM(SUM(revenue)) OVER (), 2)  AS revenue_share_pct
FROM ranked
GROUP BY quartile
ORDER BY quartile;