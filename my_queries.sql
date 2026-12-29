-- 24ADI008 Lab 1 · Exercise 2: my answers
-- Name: Piriyadharshini N            Roll number: 24BAD086
-- Write each query under its heading, run it in psql or pgAdmin, and check it against the "Check" column of the manual.

SET search_path TO public;

-- Q1 Revenue per restaurant (delivered orders only), highest first

-- Q1
SELECT
    r.name AS restaurant,
    COUNT(o.order_id) AS order_count,
    SUM(ot.order_amount) AS revenue
FROM restaurants r
JOIN orders o
    ON r.restaurant_id = o.restaurant_id
JOIN order_totals ot
    ON o.order_id = ot.order_id
WHERE ot.status = 'DELIVERED'
GROUP BY r.restaurant_id, r.name
ORDER BY revenue DESC;

-- Q2 Loyal customers: 20 or more delivered orders

-- Q2
SELECT
    c.customer_id,
    c.name,
    COUNT(o.order_id) AS delivered_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.status = 'DELIVERED'
GROUP BY c.customer_id, c.name
HAVING COUNT(o.order_id) >= 20
ORDER BY delivered_orders DESC;

-- Q3 Dishes that were never ordered

-- Q3
SELECT
    d.dish_id,
    d.dish_name
FROM dishes d
LEFT JOIN order_items oi
    ON d.dish_id = oi.dish_id
WHERE oi.dish_id IS NULL
ORDER BY d.dish_id;

-- Q4 Average order value by customer segment (use a CTE)

-- Q4
WITH segment_orders AS (
    SELECT
        c.segment,
        ot.order_id,
        ot.order_amount
    FROM customers AS c
    JOIN order_totals AS ot
        ON ot.customer_id = c.customer_id
    WHERE ot.status = 'DELIVERED'
)
SELECT
    segment,
    COUNT(order_id) AS orders,
    ROUND(AVG(order_amount), 2) AS avg_order_value
FROM segment_orders
GROUP BY segment
ORDER BY avg_order_value DESC;

-- Q5 Top 2 dishes by quantity sold within each restaurant (RANK window)

-- Q5
WITH dish_qty AS (
    SELECT
        r.name AS restaurant,
        d.dish_name,
        SUM(oi.qty) AS qty_sold
    FROM restaurants r
    JOIN dishes d
        ON r.restaurant_id = d.restaurant_id
    JOIN order_items oi
        ON d.dish_id = oi.dish_id
    GROUP BY r.name, d.dish_id, d.dish_name
),
ranked AS (
    SELECT
        restaurant,
        dish_name,
        qty_sold,
        RANK() OVER (
            PARTITION BY restaurant
            ORDER BY qty_sold DESC
        ) AS rnk
    FROM dish_qty
)
SELECT
    restaurant,
    dish_name,
    rnk,
    qty_sold
FROM ranked
WHERE rnk <= 2
ORDER BY restaurant, rnk, dish_name;

-- Q6 Daily revenue with running total

-- Q6
SELECT
    order_ts::date AS day,
    SUM(order_amount) AS revenue,
    SUM(SUM(order_amount)) OVER (
        ORDER BY order_ts::date
    ) AS running_revenue
FROM order_totals
WHERE status = 'DELIVERED'
GROUP BY order_ts::date
ORDER BY day;

-- Q7 Day-over-day change in order count (LAG)

-- Q7
WITH daily_orders AS (
    SELECT
        order_ts::date AS day,
        COUNT(*) AS orders
    FROM orders
    GROUP BY order_ts::date
),
daily_changes AS (
    SELECT
        day,
        orders,
        LAG(orders) OVER (
            ORDER BY day
        ) AS prev_day_orders
    FROM daily_orders
)
SELECT
    day,
    orders,
    prev_day_orders,
    orders - prev_day_orders AS change_from_previous_day
FROM daily_changes
ORDER BY day;

-- Q8 Delivery speed bands per vehicle type

-- Q8
SELECT
    r.vehicle,
    COUNT(*) FILTER (
        WHERE o.delivery_minutes <= 25
    ) AS fast,
    COUNT(*) FILTER (
        WHERE o.delivery_minutes BETWEEN 26 AND 40
    ) AS normal,
    COUNT(*) FILTER (
        WHERE o.delivery_minutes > 40
    ) AS late,
    ROUND(AVG(o.delivery_minutes)::numeric, 1) AS avg_minutes
FROM orders o
JOIN riders r
    ON o.rider_id = r.rider_id
WHERE o.status = 'DELIVERED'
GROUP BY r.vehicle
ORDER BY r.vehicle DESC;

-- Q9 Big orders: more than twice the customer's own average order value

-- Q9
SELECT
    ot.order_id,
    c.customer_id,
    c.name AS customer,
    ot.order_amount
FROM order_totals AS ot
JOIN customers AS c
    ON c.customer_id = ot.customer_id
WHERE ot.status = 'DELIVERED'
  AND ot.order_amount > 2 * (
      SELECT AVG(customer_orders.order_amount)
      FROM order_totals AS customer_orders
      WHERE customer_orders.customer_id = ot.customer_id
        AND customer_orders.status = 'DELIVERED'
  )
ORDER BY ot.order_amount DESC, ot.order_id;

-- Q10 Revenue by city and cuisine with subtotals (ROLLUP)

-- Q10
SELECT
    r.city,
    r.cuisine,
    SUM(ot.order_amount) AS revenue
FROM restaurants r
JOIN orders o
    ON r.restaurant_id = o.restaurant_id
JOIN order_totals ot
    ON o.order_id = ot.order_id
WHERE ot.status = 'DELIVERED'
GROUP BY ROLLUP (r.city, r.cuisine)
ORDER BY
    r.city NULLS LAST,
    r.cuisine NULLS LAST;

-- C1 (challenge) Busiest hour on weekdays and on weekends

-- C1
WITH hourly_orders AS (
    SELECT
        CASE
            WHEN EXTRACT(ISODOW FROM order_ts) IN (6, 7)
                THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,
        EXTRACT(HOUR FROM order_ts) AS hour,
        COUNT(*) AS orders
    FROM orders
    GROUP BY day_type, hour
),
ranked AS (
    SELECT
        day_type,
        hour,
        orders,
        RANK() OVER (
            PARTITION BY day_type
            ORDER BY orders DESC
        ) AS rnk
    FROM hourly_orders
)
SELECT
    day_type,
    hour,
    orders
FROM ranked
WHERE rnk = 1
ORDER BY day_type;

-- C2 (challenge) Each rider's share of all delivered orders

-- C2
SELECT
    r.rider_id,
    r.name,
    COUNT(*) AS delivered_orders,
    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (),
        1
    ) AS share_pct
FROM riders r
JOIN orders o
    ON r.rider_id = o.rider_id
WHERE o.status = 'DELIVERED'
GROUP BY r.rider_id, r.name
ORDER BY delivered_orders DESC;