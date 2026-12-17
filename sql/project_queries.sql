-- Olist E-Commerce Analytics: core business queries (SQLite)

-- 1. Overall revenue, order count and average payment (delivered orders)
SELECT COUNT(DISTINCT o.order_id) AS total_orders,
       ROUND(SUM(p.payment_value), 2) AS total_revenue,
       ROUND(AVG(p.payment_value), 2) AS avg_payment
FROM olist_orders_dataset o
INNER JOIN olist_order_payments_dataset p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered';

-- 2. Monthly revenue trend
SELECT STRFTIME('%Y-%m', o.order_purchase_timestamp) AS month,
       COUNT(DISTINCT o.order_id) AS total_orders,
       ROUND(SUM(p.payment_value), 2) AS monthly_revenue
FROM olist_orders_dataset o
INNER JOIN olist_order_payments_dataset p ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY month
ORDER BY month;

-- 3. Revenue by payment method
SELECT payment_type,
       COUNT(*) AS total_payments,
       ROUND(SUM(payment_value), 2) AS total_revenue,
       ROUND(AVG(payment_value), 2) AS avg_payment
FROM olist_order_payments_dataset
GROUP BY payment_type
ORDER BY total_revenue DESC;

-- 4. Delivery performance: on time vs late vs not delivered
SELECT CASE
           WHEN order_delivered_customer_date IS NULL THEN 'Not Delivered'
           WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 'On Time'
           ELSE 'Late'
       END AS delivery_status,
       COUNT(*) AS total_orders,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS percentage
FROM olist_orders_dataset
GROUP BY delivery_status
ORDER BY total_orders DESC;

-- 5. Top 10 customer states by revenue
SELECT c.customer_state,
       COUNT(DISTINCT o.order_id) AS total_orders,
       ROUND(SUM(p.payment_value), 2) AS total_revenue
FROM olist_orders_dataset o
INNER JOIN olist_order_payments_dataset p ON o.order_id = p.order_id
INNER JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY total_revenue DESC
LIMIT 10;

-- 6. Delivery time in days (average, fastest, slowest)
SELECT ROUND(AVG(JULIANDAY(order_delivered_customer_date) - JULIANDAY(order_purchase_timestamp)), 1) AS avg_days,
       ROUND(MIN(JULIANDAY(order_delivered_customer_date) - JULIANDAY(order_purchase_timestamp)), 1) AS fastest_days,
       ROUND(MAX(JULIANDAY(order_delivered_customer_date) - JULIANDAY(order_purchase_timestamp)), 1) AS slowest_days
FROM olist_orders_dataset
WHERE order_delivered_customer_date IS NOT NULL;

-- 7. Order status breakdown
SELECT order_status,
       COUNT(*) AS total_orders,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS percentage
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY total_orders DESC;

-- 8. Revenue by number of installments (top 10 plans by volume)
SELECT payment_installments,
       COUNT(*) AS total_payments,
       ROUND(SUM(payment_value), 2) AS total_revenue,
       ROUND(AVG(payment_value), 2) AS avg_payment
FROM olist_order_payments_dataset
GROUP BY payment_installments
ORDER BY total_payments DESC
LIMIT 10;

-- 9. Month-over-month revenue change (window function: LAG)
SELECT month,
       monthly_revenue,
       LAG(monthly_revenue) OVER (ORDER BY month) AS prev_month,
       ROUND((monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY month)) * 100.0
             / LAG(monthly_revenue) OVER (ORDER BY month), 2) AS mom_pct_change
FROM (
    SELECT STRFTIME('%Y-%m', o.order_purchase_timestamp) AS month,
           ROUND(SUM(p.payment_value), 2) AS monthly_revenue
    FROM olist_orders_dataset o
    INNER JOIN olist_order_payments_dataset p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY month
)
ORDER BY month;

-- 10. Customer value segments (grouped by real customer: customer_unique_id)
SELECT CASE
           WHEN total_spent > 1000 THEN 'High Value'
           WHEN total_spent >= 500 THEN 'Mid Value'
           ELSE 'Low Value'
       END AS segment,
       COUNT(*) AS total_customers,
       ROUND(AVG(total_spent), 2) AS avg_spend
FROM (
    SELECT c.customer_unique_id,
           SUM(p.payment_value) AS total_spent
    FROM olist_orders_dataset o
    INNER JOIN olist_order_payments_dataset p ON o.order_id = p.order_id
    INNER JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
GROUP BY segment
ORDER BY avg_spend DESC;