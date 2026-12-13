-- Business and analytical queries for retail_db

USE retail_db;

-- 1. Available products in stock
SELECT
    product_id,
    product_name,
    category,
    price,
    stock_quantity
FROM products
WHERE stock_quantity > 0
ORDER BY category ASC, price DESC;

-- 2. Low-stock products (< 10 units)
SELECT
    product_id,
    product_name,
    category,
    stock_quantity
FROM products
WHERE stock_quantity < 10
ORDER BY stock_quantity ASC, product_name ASC;

-- 3. Customer order history (INNER JOIN)
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.city,
    o.order_id,
    o.order_date,
    p.product_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price) AS line_total
FROM customers AS c
INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN products AS p
    ON oi.product_id = p.product_id
ORDER BY o.order_date DESC, o.order_id ASC, p.product_name ASC;

-- 4. Total sales revenue, orders, and units sold
SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_units_sold,
    SUM(quantity * unit_price) AS total_sales_revenue
FROM order_items;

-- 5. Top 5 selling products by quantity
SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(oi.quantity) AS units_sold,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM products AS p
INNER JOIN order_items AS oi
    ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name, p.category
ORDER BY units_sold DESC, total_revenue DESC
LIMIT 5;

-- 6. Monthly revenue
SELECT
    DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.unit_price) AS monthly_revenue
FROM orders AS o
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
GROUP BY sales_month
ORDER BY sales_month ASC;

-- 7. Top 5 highest-spending customers
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.city,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.quantity * oi.unit_price) AS total_spent
FROM customers AS c
INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
GROUP BY c.customer_id, c.name, c.city
ORDER BY total_spent DESC
LIMIT 5;

-- 8. Repeat customers with 3+ orders (GROUP BY + HAVING)
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.city,
    COUNT(o.order_id) AS order_count
FROM customers AS c
INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.name, c.city
HAVING COUNT(o.order_id) >= 3
ORDER BY order_count DESC, c.name ASC;

-- 9. Customers who never placed an order (LEFT JOIN)
SELECT
    c.customer_id,
    c.name AS customer_name,
    c.email,
    c.city
FROM customers AS c
LEFT JOIN orders AS o
    ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id ASC;

-- 10. Average order value (CTE)
WITH order_totals AS (
    SELECT
        order_id,
        SUM(quantity * unit_price) AS order_total
    FROM order_items
    GROUP BY order_id
)
SELECT
    COUNT(*) AS total_orders,
    ROUND(MIN(order_total), 2) AS min_order_value,
    ROUND(MAX(order_total), 2) AS max_order_value,
    ROUND(AVG(order_total), 2) AS average_order_value
FROM order_totals;

-- 11. Category-wise sales
SELECT
    p.category,
    COUNT(DISTINCT oi.order_id) AS orders_containing_category,
    SUM(oi.quantity) AS units_sold,
    SUM(oi.quantity * oi.unit_price) AS category_revenue
FROM products AS p
INNER JOIN order_items AS oi
    ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;

-- 12. Products never sold (LEFT JOIN)
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.price,
    p.stock_quantity
FROM products AS p
LEFT JOIN order_items AS oi
    ON p.product_id = oi.product_id
WHERE oi.item_id IS NULL
ORDER BY p.product_id ASC;

-- 13. Products priced above catalog average (Subquery)
SELECT
    product_id,
    product_name,
    category,
    price
FROM products
WHERE price > (
    SELECT AVG(price)
    FROM products
)
ORDER BY price DESC;

-- 14. Rank products by revenue (CTE + Window function)
WITH product_revenue AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category,
        SUM(oi.quantity) AS units_sold,
        SUM(oi.quantity * oi.unit_price) AS total_revenue
    FROM products AS p
    INNER JOIN order_items AS oi
        ON p.product_id = oi.product_id
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank,
    product_id,
    product_name,
    category,
    units_sold,
    total_revenue
FROM product_revenue
ORDER BY revenue_rank ASC, product_name ASC;

-- 15. Monthly running revenue (CTE + Window function)
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_date, '%Y-%m') AS sales_month,
        SUM(oi.quantity * oi.unit_price) AS monthly_revenue
    FROM orders AS o
    INNER JOIN order_items AS oi
        ON o.order_id = oi.order_id
    GROUP BY DATE_FORMAT(o.order_date, '%Y-%m')
)
SELECT
    sales_month,
    monthly_revenue,
    SUM(monthly_revenue) OVER (ORDER BY sales_month) AS cumulative_revenue
FROM monthly_sales
ORDER BY sales_month ASC;

-- 16. Insert a new customer
INSERT INTO customers (name, email, city)
VALUES ('Riya Deshmukh', 'riya.deshmukh@email.com', 'Nagpur');

-- 17. Restock low-stock product (USB-C Hub)
UPDATE products
SET stock_quantity = stock_quantity + 10
WHERE product_id = 3;

-- 18. Delete test customer
DELETE FROM customers
WHERE email = 'riya.deshmukh@email.com';

-- Query order summary view
SELECT *
FROM vw_order_summary
ORDER BY order_date DESC, order_id DESC
LIMIT 10;

-- Test stored procedure:
-- CALL sp_place_order(1, 1, 2);
