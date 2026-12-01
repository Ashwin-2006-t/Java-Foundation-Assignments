-- Day 6 - Retail Sales Reporting
-- Database creation and sample data insertion
-- MySQL 8.4 LTS

-- 1. Create database
CREATE DATABASE IF NOT EXISTS retail_sales;

USE retail_sales;

-- 2. Create customers table

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL
);

-- 3. Create products table

CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(100) NOT NULL
);

-- 4. Create orders table

CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT,
    order_date DATE NOT NULL,
    payment_status VARCHAR(30),

    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);

-- 5. Create order_items table

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (order_id)
        REFERENCES orders(order_id),

    FOREIGN KEY (product_id)
        REFERENCES products(product_id)
);

-- 6. Insert sample customers

INSERT INTO customers (customer_name, city)
VALUES
('Ashwin', 'Chennai'),
('Rahul', 'Bangalore'),
('Priya', 'Chennai'),
('Arun', 'Hyderabad'),
('Sneha', 'Coimbatore'),
('Karthik', 'Madurai');

-- 7. Insert sample products

INSERT INTO products (product_name, category)
VALUES
('Laptop', 'Electronics'),
('Mobile', 'Electronics'),
('Keyboard', 'Accessories'),
('Mouse', 'Accessories'),
('T Shirt', 'Clothing'),
('Shoes', 'Clothing');

-- 8. Insert sample orders

INSERT INTO orders (customer_id, order_date, payment_status)
VALUES
(1, '2026-11-01', 'PAID'),
(1, '2026-11-03', 'PAID'),
(1, '2026-11-05', 'PENDING'),
(1, '2026-11-10', 'PAID'),
(2, '2026-11-02', 'PAID'),
(2, '2026-11-05', 'PAID'),
(2, '2026-11-12', NULL),
(3, '2026-11-15', 'UNPAID'),
(4, '2026-11-20', 'PAID');

-- 9. Insert sample order items

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES
-- Order 1
(1, 1, 1, 50000),
(1, 3, 2, 1000),
-- Order 2
(2, 2, 1, 20000),
(2, 4, 2, 500),
-- Order 3
(3, 5, 3, 800),
-- Order 4
(4, 1, 1, 50000),
(4, 6, 1, 2500),
-- Order 5
(5, 2, 2, 20000),
-- Order 6
(6, 3, 3, 1000),
(6, 4, 2, 500),
-- Order 7
(7, 5, 2, 800),
-- Order 8
(8, 6, 2, 2500),
-- Order 9
(9, 1, 1, 50000),
(9, 2, 1, 20000);


-- 1. Top 5 products by revenue
-- Calculate product revenue using quantity and unit price.
-- Display the products with the highest revenue first.

SELECT
    p.product_name,
    SUM(oi.quantity * oi.unit_price) AS total_revenue
FROM products p
JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_revenue DESC
LIMIT 5;

-- 2. Month-wise sales
-- Calculate total sales for each month.
-- DATE_FORMAT is used to display the month and year.

SELECT
    DATE_FORMAT(o.order_date, '%M %Y') AS sales_month,
    SUM(oi.quantity * oi.unit_price) AS total_sales
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    YEAR(o.order_date),
    MONTH(o.order_date),
    DATE_FORMAT(o.order_date, '%M %Y')
ORDER BY
    YEAR(o.order_date),
    MONTH(o.order_date);


-- 3. Customers who placed more than 3 orders
-- COUNT is used to count the orders placed by each customer.
-- HAVING filters customers with more than 3 orders.

SELECT
    c.customer_id,
    UPPER(c.customer_name) AS customer_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(o.order_id) > 3
ORDER BY total_orders DESC;


-- 4. Average basket value by city
-- First calculate the total value of each order.
-- Then find the average order value for each city.

SELECT
    c.city,
    ROUND(AVG(order_total), 2) AS average_basket_value
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN (
    SELECT
        order_id,
        SUM(quantity * unit_price) AS order_total
    FROM order_items
    GROUP BY order_id
) order_values
    ON o.order_id = order_values.order_id
GROUP BY c.city
ORDER BY average_basket_value DESC;


-- 5. Orders without payment
-- LEFT JOIN keeps all orders.
-- Orders with no payment are identified using NULL payment status.

SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    CONCAT('Order #', o.order_id) AS order_details,
    o.payment_status
FROM orders o
WHERE o.payment_status IS NULL
   OR o.payment_status <> 'PAID';


-- 6. Customers who have not placed any orders
-- LEFT JOIN returns all customers.
-- If order_id is NULL, the customer has no matching order.

SELECT
    c.customer_id,
    UPPER(c.customer_name) AS customer_name,
    c.city
FROM customers c
LEFT JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;


-- 7. Product category revenue share
-- Calculate total revenue for each category.
-- Compare category revenue with the overall revenue.
-- ROUND is used to display the percentage neatly.

SELECT
    p.category,
    SUM(oi.quantity * oi.unit_price) AS category_revenue,
    ROUND(
        SUM(oi.quantity * oi.unit_price) * 100 /
        (SELECT SUM(quantity * unit_price)
         FROM order_items),
        2
    ) AS revenue_share_percentage
FROM products p
JOIN order_items oi
    ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;


-- 8. Day with the highest sales
-- Group sales by date and find the day with the highest revenue.

SELECT
    DATE(o.order_date) AS sales_date,
    DATE_FORMAT(o.order_date, '%W') AS day_name,
    SUM(oi.quantity * oi.unit_price) AS total_sales
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY DATE(o.order_date), DATE_FORMAT(o.order_date, '%W')
ORDER BY total_sales DESC
LIMIT 1;


-- 9. Demonstrating NULL behaviour in aggregate functions
-- COUNT(*) counts all rows.
-- COUNT(payment_status) counts only non-NULL values.
-- SUM and AVG ignore NULL values.

SELECT
    COUNT(*) AS total_rows,
    COUNT(payment_status) AS non_null_payment_status,
    SUM(quantity * unit_price) AS total_amount,
    AVG(quantity * unit_price) AS average_amount
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id;


-- 10. Difference between WHERE and HAVING
-- WHERE filters individual orders before grouping.
-- HAVING filters customers after grouping.
-- This query finds customers with more than 3 orders
-- placed from January 2026 onwards.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
WHERE o.order_date >= '2026-01-01'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(o.order_id) > 3
ORDER BY total_orders DESC;


-- 11. String, date and mathematical function examples
-- UPPER converts names to uppercase.
-- CONCAT combines customer name and city.
-- DATEDIFF calculates the number of days since the order.
-- DATE_FORMAT displays the date in a readable format.
-- ROUND rounds the order amount to 2 decimal places.

SELECT
    o.order_id,
    UPPER(c.customer_name) AS customer_name,
    CONCAT(c.customer_name, ' - ', c.city) AS customer_details,
    DATE_FORMAT(o.order_date, '%d-%M-%Y') AS order_date,
    DATEDIFF(CURDATE(), o.order_date) AS days_since_order,
    ROUND(SUM(oi.quantity * oi.unit_price), 2) AS order_amount
FROM customers c
JOIN orders o
    ON c.customer_id = o.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
GROUP BY
    o.order_id,
    c.customer_name,
    c.city,
    o.order_date
ORDER BY o.order_date DESC;
