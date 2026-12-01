-- =========================================================
-- FILE: views.sql
-- SET 1: RETAIL ORDER FULFILMENT
-- MySQL 8.4
-- =========================================================

CREATE DATABASE IF NOT EXISTS retail_order_fulfilment;
USE retail_order_fulfilment;


-- =========================================================
-- 1. DROP TABLES IF THEY ALREADY EXIST
-- =========================================================

DROP TABLE IF EXISTS order_followups;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS suppliers;
DROP TABLE IF EXISTS customers;


-- =========================================================
-- 2. CREATE TABLES
-- =========================================================

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE
);

CREATE TABLE suppliers (
    supplier_id INT PRIMARY KEY AUTO_INCREMENT,
    supplier_name VARCHAR(100) NOT NULL
);

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(100) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    supplier_id INT NOT NULL,
    stock_quantity INT NOT NULL DEFAULT 0,
    reorder_level INT NOT NULL DEFAULT 5,

    FOREIGN KEY (supplier_id)
        REFERENCES suppliers(supplier_id),

    CHECK (selling_price >= 0),
    CHECK (cost_price >= 0),
    CHECK (stock_quantity >= 0),
    CHECK (reorder_level >= 0)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    order_status VARCHAR(30) NOT NULL DEFAULT 'PENDING',

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
        REFERENCES products(product_id),

    CHECK (quantity > 0),
    CHECK (unit_price >= 0)
);

CREATE TABLE order_followups (
    followup_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    followup_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    followup_note VARCHAR(255) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES orders(order_id),

    UNIQUE KEY uq_order_followup (order_id)
);


-- =========================================================
-- 3. INSERT SAMPLE DATA
-- =========================================================

INSERT INTO customers (customer_name, email) VALUES
('Ashwin', 'ashwin@example.com'),
('Rahul', 'rahul@example.com'),
('Priya', 'priya@example.com'),
('Sneha', 'sneha@example.com');

INSERT INTO suppliers (supplier_name) VALUES
('ABC Electronics'),
('Global Supplies'),
('Smart Products');

INSERT INTO products
(product_name, selling_price, cost_price, supplier_id,
 stock_quantity, reorder_level)
VALUES
('Laptop', 50000, 42000, 1, 20, 5),
('Keyboard', 1500, 900, 2, 15, 5),
('Mouse', 800, 450, 2, 3, 5),
('Monitor', 12000, 9500, 3, 2, 4),
('Headphones', 2500, 1600, 1, 30, 8);


-- Existing orders for testing the views and cursor procedure.

INSERT INTO orders
(customer_id, order_date, order_status)
VALUES
(1, DATE_SUB(NOW(), INTERVAL 5 DAY), 'PENDING'),
(2, DATE_SUB(NOW(), INTERVAL 2 DAY), 'PENDING'),
(3, DATE_SUB(NOW(), INTERVAL 6 DAY), 'DELIVERED'),
(4, NOW(), 'PENDING');

INSERT INTO order_items
(order_id, product_id, quantity, unit_price)
VALUES
(1, 1, 1, 50000),
(1, 2, 2, 1500),
(2, 3, 1, 800),
(3, 4, 1, 12000),
(4, 5, 2, 2500);


-- =========================================================
-- 4. VIEW 1: VW_ORDER_SUMMARY
-- Hides cost_price and supplier details.
-- Displays customer and order information.
-- =========================================================

CREATE OR REPLACE VIEW vw_order_summary AS
SELECT
    o.order_id,
    c.customer_id,
    c.customer_name,
    o.order_date,
    o.order_status,
    COUNT(oi.order_item_id) AS total_items,
    COALESCE(
        SUM(oi.quantity * oi.unit_price),
        0
    ) AS order_total
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
LEFT JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    c.customer_id,
    c.customer_name,
    o.order_date,
    o.order_status;


-- Test View 1

SELECT * FROM vw_order_summary;


-- =========================================================
-- 5. VIEW 2: VW_LOW_STOCK
-- Displays products whose stock is at or below
-- their reorder level.
--
-- This is a single-table, updatable view.
-- WITH CHECK OPTION prevents updates that make
-- the product no longer satisfy the view condition.
-- =========================================================

CREATE OR REPLACE VIEW vw_low_stock AS
SELECT
    product_id,
    product_name,
    stock_quantity,
    reorder_level
FROM products
WHERE stock_quantity <= reorder_level
WITH CHECK OPTION;


-- Test View 2

SELECT * FROM vw_low_stock;


-- =========================================================
-- 6. DEMONSTRATE UPDATABLE VIEW
-- Mouse currently has stock 3 and reorder level 5.
-- Updating stock to 4 still satisfies the view condition.
-- =========================================================

UPDATE vw_low_stock
SET stock_quantity = 4
WHERE product_id = 3;

SELECT * FROM vw_low_stock
WHERE product_id = 3;


-- =========================================================
-- 7. DEMONSTRATE WITH CHECK OPTION
-- This update should fail because stock 10 is greater
-- than reorder level 5, so the row would leave the view.
-- =========================================================

-- Run separately to see the error:
-- UPDATE vw_low_stock
-- SET stock_quantity = 10
-- WHERE product_id = 3;

-- Expected: Error because the updated row does not
-- satisfy the vw_low_stock WHERE condition.