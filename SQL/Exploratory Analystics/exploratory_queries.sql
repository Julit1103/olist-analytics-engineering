-- =========================================================
-- OLIST ANALYTICS ENGINEERING PROJECT
-- Exploratory SQL Analysis Queries (Q1–Q19)
-- Tech Stack: Snowflake SQL
-- =========================================================



-- =========================================================
-- Q1. Total Number of Customers
-- Concepts:
-- COUNT
-- Basic Aggregation
-- =========================================================

SELECT COUNT(*) AS total_customers
FROM RAW.customers;



-- =========================================================
-- Q2. Total Number of Orders
-- Concepts:
-- COUNT
-- Basic Aggregation
-- =========================================================

SELECT COUNT(*) AS total_orders
FROM RAW.orders;



-- =========================================================
-- Q3. Count of Orders by Status
-- Concepts:
-- GROUP BY
-- Aggregations
-- Business KPI Analysis
-- =========================================================

SELECT 
    order_status,
    COUNT(order_id) AS total_orders
FROM RAW.orders
GROUP BY order_status
ORDER BY total_orders DESC;



-- =========================================================
-- Q4. Total Payment Value
-- Concepts:
-- SUM
-- Revenue Analysis
-- =========================================================

SELECT SUM(payment_value) AS total_payment_value
FROM RAW.payments;



-- =========================================================
-- Q5. Orders Per Month
-- Concepts:
-- DATE_TRUNC
-- Time Series Analysis
-- Monthly Trend Analysis
-- =========================================================

SELECT 
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    COUNT(order_id) AS total_orders
FROM RAW.orders
GROUP BY order_month
ORDER BY order_month;



-- =========================================================
-- Q6. Top 10 States by Number of Customers
-- Concepts:
-- GROUP BY
-- DISTINCT COUNT
-- Ranking Analysis
-- =========================================================

SELECT 
    customer_state,
    COUNT(DISTINCT customer_id) AS total_customers
FROM RAW.customers
GROUP BY customer_state
ORDER BY total_customers DESC
LIMIT 10;



-- =========================================================
-- Q7. Top 10 States by Number of Orders
-- Concepts:
-- INNER JOIN
-- Aggregation
-- Geographic Order Analysis
-- =========================================================

SELECT 
    c.customer_state,
    COUNT(o.order_id) AS total_orders
FROM RAW.customers c
INNER JOIN RAW.orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC
LIMIT 10;



-- =========================================================
-- Q8. Total Revenue from Order Items
-- Concepts:
-- SUM
-- Revenue Metrics
-- =========================================================

SELECT 
    SUM(price) AS total_revenue
FROM RAW.order_items;



-- =========================================================
-- Q9. Top 10 Product Categories by Revenue
-- Concepts:
-- JOINS
-- GROUP BY
-- Product Revenue Analysis
-- =========================================================

SELECT 
    p.product_category_name,
    SUM(oi.price) AS total_revenue
FROM RAW.products p
INNER JOIN RAW.order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.product_category_name
ORDER BY total_revenue DESC
LIMIT 10;



-- =========================================================
-- Q10. Average Payment Value by Payment Type
-- Concepts:
-- AVG
-- GROUP BY
-- Payment Behavior Analysis
-- =========================================================

SELECT 
    payment_type,
    AVG(payment_value) AS avg_payment_value
FROM RAW.payments
GROUP BY payment_type
ORDER BY avg_payment_value DESC;



-- =========================================================
-- Q11. Rank Customers by Spending
-- Concepts:
-- CTEs
-- Window Functions
-- RANK()
-- Customer Analytics
-- =========================================================

WITH customer_spending AS (
    SELECT 
        c.customer_id,
        SUM(p.payment_value) AS total_spending
    FROM RAW.customers c
    INNER JOIN RAW.orders o
        ON c.customer_id = o.customer_id
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
    GROUP BY c.customer_id
)

SELECT 
    customer_id,
    total_spending,
    RANK() OVER (ORDER BY total_spending DESC) AS spending_rank
FROM customer_spending
ORDER BY spending_rank
LIMIT 20;



-- =========================================================
-- Q12. Compare ROW_NUMBER, RANK, and DENSE_RANK
-- Concepts:
-- Window Functions
-- Ranking Functions
-- Revenue Ranking
-- =========================================================

WITH product_revenue AS (
    SELECT 
        p.product_id,
        p.product_category_name,
        SUM(oi.price) AS revenue
    FROM RAW.products p
    INNER JOIN RAW.order_items oi
        ON p.product_id = oi.product_id
    GROUP BY p.product_id, p.product_category_name
)

SELECT 
    product_id,
    product_category_name,
    revenue,
    RANK() OVER (ORDER BY revenue DESC) AS rank_value,
    DENSE_RANK() OVER (ORDER BY revenue DESC) AS dense_rank_value,
    ROW_NUMBER() OVER (ORDER BY revenue DESC) AS row_num
FROM product_revenue
ORDER BY revenue DESC
LIMIT 50;



-- =========================================================
-- Q13. Running Total of Monthly Revenue
-- Concepts:
-- Window Functions
-- Running Totals
-- Cumulative Revenue
-- =========================================================

WITH monthly_revenue AS (
    SELECT 
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        SUM(p.payment_value) AS revenue
    FROM RAW.orders o
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
    GROUP BY month
)

SELECT 
    month,
    revenue,
    SUM(revenue) OVER (
        ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_revenue
FROM monthly_revenue
ORDER BY month;



-- =========================================================
-- Q14. Month-over-Month Growth using LAG and LEAD
-- Concepts:
-- LAG()
-- LEAD()
-- Growth Analysis
-- Time Intelligence
-- =========================================================

WITH monthly_revenue AS (
    SELECT 
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        SUM(p.payment_value) AS revenue
    FROM RAW.orders o
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
    GROUP BY month
),

revenue_comparison AS (
    SELECT 
        month,
        revenue,
        LAG(revenue) OVER (ORDER BY month) AS previous_month_revenue,
        LEAD(revenue) OVER (ORDER BY month) AS next_month_revenue
    FROM monthly_revenue
)

SELECT 
    TO_CHAR(month, 'MMMM YYYY') AS month_year,
    revenue,
    previous_month_revenue,
    next_month_revenue,
    ROUND(
        (
            (revenue - previous_month_revenue)
            / NULLIF(previous_month_revenue, 0)
        ) * 100,
        2
    ) AS mom_growth_percent
FROM revenue_comparison
ORDER BY month;



-- =========================================================
-- Q15. Top 5 States by Revenue with Customers and Orders
-- Concepts:
-- Multiple CTEs
-- Multi-table Aggregation
-- Business KPI Analysis
-- =========================================================

WITH state_revenue AS (
    SELECT 
        c.customer_state,
        SUM(p.payment_value) AS total_revenue
    FROM RAW.customers c
    INNER JOIN RAW.orders o
        ON c.customer_id = o.customer_id
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
    GROUP BY c.customer_state
),

state_customers AS (
    SELECT 
        customer_state,
        COUNT(DISTINCT customer_id) AS total_customers
    FROM RAW.customers
    GROUP BY customer_state
),

state_orders AS (
    SELECT 
        c.customer_state,
        COUNT(o.order_id) AS total_orders
    FROM RAW.customers c
    INNER JOIN RAW.orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_state
)

SELECT 
    sr.customer_state,
    sr.total_revenue,
    sc.total_customers,
    so.total_orders
FROM state_revenue sr
INNER JOIN state_customers sc
    ON sr.customer_state = sc.customer_state
INNER JOIN state_orders so
    ON sr.customer_state = so.customer_state
ORDER BY sr.total_revenue DESC
LIMIT 5;



-- =========================================================
-- Q16. Top 20% Customers by Spending
-- Concepts:
-- NTILE()
-- PERCENT_RANK()
-- Percentile Analysis
-- Customer Segmentation
-- =========================================================

WITH customer_spending AS (
    SELECT 
        c.customer_id,
        c.customer_state,
        SUM(p.payment_value) AS total_spending
    FROM RAW.customers c
    INNER JOIN RAW.orders o
        ON c.customer_id = o.customer_id
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
    GROUP BY c.customer_id, c.customer_state
)

SELECT 
    customer_id,
    customer_state,
    total_spending,
    NTILE(5) OVER (ORDER BY total_spending DESC) AS spending_quintile,
    ROUND(
        (
            1 - PERCENT_RANK() OVER (ORDER BY total_spending DESC)
        ) * 100,
        2
    ) AS percentile_score
FROM customer_spending
QUALIFY spending_quintile = 1
ORDER BY total_spending DESC;



-- =========================================================
-- Q17. Orders Where Payment is Above Average
-- for that Payment Type
-- Concepts:
-- Correlated Subqueries
-- Window Functions
-- Analytical Comparisons
-- =========================================================


-- ---------------------------------------------------------
-- Version 1: Correlated Subquery
-- ---------------------------------------------------------

SELECT 
    o.order_id,
    o.customer_id,
    p.payment_type,
    p.payment_value
FROM RAW.orders o
INNER JOIN RAW.payments p
    ON o.order_id = p.order_id
WHERE p.payment_value > (
    SELECT AVG(p2.payment_value)
    FROM RAW.payments p2
    WHERE p2.payment_type = p.payment_type
)
ORDER BY p.payment_type, p.payment_value DESC;



-- ---------------------------------------------------------
-- Version 2: Window Function Approach
-- ---------------------------------------------------------

WITH payment_comparison AS (
    SELECT 
        o.order_id,
        o.customer_id,
        p.payment_type,
        p.payment_value,
        AVG(p.payment_value) OVER (
            PARTITION BY p.payment_type
        ) AS avg_payment
    FROM RAW.orders o
    INNER JOIN RAW.payments p
        ON o.order_id = p.order_id
)

SELECT 
    order_id,
    customer_id,
    payment_type,
    payment_value,
    avg_payment
FROM payment_comparison
WHERE payment_value > avg_payment
ORDER BY payment_type, payment_value DESC;



-- =========================================================
-- Q18. Order Value as Percentage of Customer Spending
-- Concepts:
-- Scalar Subqueries
-- Correlated Subqueries
-- Percentage Contribution Analysis
-- =========================================================

WITH order_payments AS (
    SELECT 
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM RAW.payments
    GROUP BY order_id
)

SELECT 
    c.customer_id,
    o.order_id,
    op.order_payment_value,

    (
        SELECT SUM(op2.order_payment_value)
        FROM RAW.orders o2
        INNER JOIN order_payments op2
            ON o2.order_id = op2.order_id
        WHERE o2.customer_id = c.customer_id
    ) AS total_spending,

    ROUND(
        (
            op.order_payment_value /
            NULLIF(
                (
                    SELECT SUM(op2.order_payment_value)
                    FROM RAW.orders o2
                    INNER JOIN order_payments op2
                        ON o2.order_id = op2.order_id
                    WHERE o2.customer_id = c.customer_id
                ),
                0
            )
        ) * 100,
        2
    ) AS percentage_of_total

FROM RAW.customers c
INNER JOIN RAW.orders o
    ON c.customer_id = o.customer_id
INNER JOIN order_payments op
    ON o.order_id = op.order_id;



-- =========================================================
-- Q19. Self Join - Competing Products
-- in the Same Category
-- Concepts:
-- Self Join
-- Product Relationship Analysis
-- =========================================================

SELECT 
    p1.product_id AS product_id_1,
    p2.product_id AS product_id_2,
    p1.product_category_name

FROM RAW.products p1

INNER JOIN RAW.products p2
    ON p1.product_category_name = p2.product_category_name
   AND p1.product_id < p2.product_id

WHERE p1.product_category_name IS NOT NULL;