# RetailDB – Retail Sales & Inventory Management

## Overview

RetailDB is a relational database project built in MySQL 8.0 to model core retail operations: managing customers, tracking product inventory, recording orders, and analyzing sales performance. It is designed with a normalized four-table schema, consistent sample data in INR, and practical SQL queries covering reporting, inventory tracking, and automated stock updates.

## Objectives

- Design a normalized relational schema using primary keys, foreign keys, and data integrity constraints.
- Populate a realistic retail dataset with customers, products, multi-month orders, and line items.
- Answer common business questions such as revenue trends, top-selling products, customer spending, and low-stock alerts using SQL.
- Automate order summaries and inventory validation using a view, a stored procedure, and a trigger.

## Technologies Used

- **MySQL 8.0** (RDBMS)
- **MySQL Workbench** (SQL development and script execution)
- **Pure SQL** (DDL, DML, DQL, views, triggers, stored procedures)

## Database Schema & Relationships

The database `retail_db` consists of four tables:

1. **`customers`** – Stores customer details (`customer_id`, `name`, `email`, `city`), with a `UNIQUE` constraint on `email`.
2. **`products`** – Stores product catalog information (`product_id`, `product_name`, `category`, `price`, `stock_quantity`), enforcing positive prices and non-negative stock via `CHECK` constraints.
3. **`orders`** – Stores order headers (`order_id`, `customer_id`, `order_date`) linked to `customers`.
4. **`order_items`** – Stores individual items within each order (`item_id`, `order_id`, `product_id`, `quantity`, `unit_price`), linking `orders` and `products`.

### Relationships

- One customer can place zero or many orders (`customers` 1 → N `orders`).
- One order contains one or many order items (`orders` 1 → N `order_items`).
- One product can appear in zero or many order items (`products` 1 → N `order_items`).

```mermaid
erDiagram
    customers ||--o{ orders : places
    orders ||--|{ order_items : contains
    products ||--o{ order_items : "ordered in"

    customers {
        int customer_id PK
        varchar name
        varchar email UK
        varchar city
    }
    products {
        int product_id PK
        varchar product_name
        varchar category
        decimal price
        int stock_quantity
    }
    orders {
        int order_id PK
        int customer_id FK
        date order_date
    }
    order_items {
        int item_id PK
        int order_id FK
        int product_id FK
        int quantity
        decimal unit_price
    }
```

## Key Functionalities

- **Inventory Monitoring**: Identify available products, low-stock items (`stock_quantity < 10`), and unsold inventory.
- **Sales & Revenue Reporting**: Calculate total revenue, monthly revenue trends, cumulative revenue, and category-wise performance.
- **Customer Insights**: Track customer order history, identify top spenders and repeat buyers, and find inactive customers with no orders.
- **Automated Order Processing**:
  - `vw_order_summary` aggregates order totals without storing redundant total columns in `orders`.
  - `trg_update_stock_before_order_item` deducts stock automatically before an item is inserted and blocks orders that would cause negative stock.
  - `sp_place_order` creates an order and its line item atomically inside a transaction.

## SQL Concepts Demonstrated

- **Constraints**: `PRIMARY KEY`, `FOREIGN KEY`, `NOT NULL`, `UNIQUE`, `DEFAULT`, `CHECK`
- **Data Manipulation**: `INSERT`, `UPDATE`, `DELETE`
- **Joins**: `INNER JOIN`, `LEFT JOIN`
- **Aggregation & Filtering**: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `GROUP BY`, `HAVING`
- **Advanced Querying**: Subqueries, Common Table Expressions (`WITH`), Window Functions (`DENSE_RANK() OVER`, `SUM() OVER`)
- **Database Objects**: View, `BEFORE INSERT` Trigger, Transactional Stored Procedure

## Project Structure

```text
RetailDB/
├── README.md
├── schema.sql
├── sample_data.sql
├── queries.sql
└── database_objects.sql
```

## How to Run in MySQL Workbench

1. Open **MySQL Workbench** and connect to your local MySQL 8.0 server.
2. Run the scripts in the following order using **File → Open SQL Script** and clicking the **Execute** (lightning bolt) icon:
   1. `schema.sql` — Creates the `retail_db` database and all four tables.
   2. `sample_data.sql` — Inserts 15 customers, 20 products, 30 orders, and 50 order items.
   3. `database_objects.sql` — Creates the view (`vw_order_summary`), trigger (`trg_update_stock_before_order_item`), and stored procedure (`sp_place_order`).
   4. `queries.sql` — Executes the analytical and operational queries.
3. To test placing a new order via the stored procedure, run:
   ```sql
   CALL sp_place_order(1, 1, 2);
   ```

## Example Queries

### 1. Monthly Revenue Trend
Groups orders by `YYYY-MM` and calculates total orders, units sold, and revenue per month:

```sql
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
```

### 2. Customers Who Have Never Placed an Order
Uses a `LEFT JOIN` from `customers` to `orders` and filters for unmatched rows (`o.order_id IS NULL`):

```sql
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
```

### 3. Rank Products by Revenue
Uses a CTE to compute total revenue per product and `DENSE_RANK()` to rank them without skipping rank numbers on ties:

```sql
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
```

## Author

Jay Varshney
