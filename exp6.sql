SELECT
    r.city,
    AVG(o.delivery_minutes) AS avg_delivery_minutes
FROM orders o
JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'DELIVERED'
GROUP BY r.city
ORDER BY r.city;

SELECT
    c.customer_id,
    c.name,
    SUM(ot.order_amount) AS total_spend
FROM customers c
JOIN order_totals ot
    ON c.customer_id = ot.customer_id
WHERE ot.status = 'DELIVERED'
GROUP BY c.customer_id, c.name
ORDER BY total_spend DESC
LIMIT 3;

SELECT
    payment_mode,
    ROUND(
        COUNT(customer_rating) * 100.0 / COUNT(*),
        2
    ) AS rated_order_percentage
FROM orders
WHERE status = 'DELIVERED'
GROUP BY payment_mode
ORDER BY payment_mode;