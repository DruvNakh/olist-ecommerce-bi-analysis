-- KPI reference: Power BI cards must reproduce these values (delivered orders with items)
WITH d AS (
    SELECT o.order_id, c.customer_unique_id,
           o.order_purchase_timestamp, o.order_delivered_customer_date, o.order_estimated_delivery_date,
           SUM(i.price) AS price
    FROM olist.orders o
    JOIN olist.customers   c ON c.customer_id = o.customer_id
    JOIN olist.order_items i ON i.order_id    = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, c.customer_unique_id, o.order_purchase_timestamp,
             o.order_delivered_customer_date, o.order_estimated_delivery_date
),
cust AS (
    SELECT customer_unique_id, COUNT(*) AS orders FROM d GROUP BY 1
)
SELECT
    (SELECT COUNT(*) FROM d)                                           AS delivered_orders,
    (SELECT ROUND(SUM(price), 2) FROM d)                               AS revenue,
    (SELECT ROUND(SUM(price) / COUNT(*), 2) FROM d)                    AS aov,
    (SELECT COUNT(*) FROM cust)                                        AS unique_customers,
    (SELECT ROUND(AVG((orders >= 2)::int) * 100, 2) FROM cust)         AS repeat_rate_pct,
    (SELECT ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400)::numeric, 2)
       FROM d WHERE order_delivered_customer_date IS NOT NULL)         AS avg_delivery_days,
    (SELECT ROUND(AVG((order_delivered_customer_date::date > order_estimated_delivery_date::date)::int) * 100, 2)
       FROM d WHERE order_delivered_customer_date IS NOT NULL)         AS late_pct,
    (SELECT ROUND(AVG(r.review_score), 3)
       FROM d JOIN olist.order_reviews r ON r.order_id = d.order_id)   AS avg_review_score;