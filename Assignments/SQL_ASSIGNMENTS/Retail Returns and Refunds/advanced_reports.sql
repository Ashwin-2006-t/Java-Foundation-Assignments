-- ==========================================================
-- SET 3: RETAIL RETURNS AND REFUNDS
-- MySQL Version: 8.4 LTS
-- Report Date: 01 December 2026
-- ==========================================================

CREATE DATABASE IF NOT EXISTS retail_returns_refunds;
USE retail_returns_refunds;

SET @report_date = '2026-12-01';


-- ==========================================================
-- 1. CREATE TABLES
-- ==========================================================

CREATE TABLE stores (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL,
    region VARCHAR(50) NOT NULL
);

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(100) NOT NULL,
    manager_id INT NULL,
    store_id INT NOT NULL,
    FOREIGN KEY (manager_id) REFERENCES employees(employee_id),
    FOREIGN KEY (store_id) REFERENCES stores(store_id)
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(100) NOT NULL
);

CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    store_id INT NOT NULL,
    employee_id INT NOT NULL,
    sale_date DATE NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (store_id) REFERENCES stores(store_id),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);

CREATE TABLE sale_items (
    sale_item_id INT PRIMARY KEY,
    sale_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (sale_id) REFERENCES sales(sale_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE returns (
    return_id INT PRIMARY KEY,
    sale_item_id INT NOT NULL,
    return_date DATE NOT NULL,
    return_quantity INT NOT NULL,
    return_reason VARCHAR(100) NOT NULL,
    FOREIGN KEY (sale_item_id) REFERENCES sale_items(sale_item_id)
);

CREATE TABLE refunds (
    refund_id INT PRIMARY KEY,
    return_id INT NULL,
    customer_id INT NULL,
    refund_date DATE NOT NULL,
    refund_amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (return_id) REFERENCES returns(return_id),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);


-- ==========================================================
-- 2. INSERT SAMPLE DATA
-- ==========================================================

-- STORES

INSERT INTO stores VALUES
(1, 'Chennai Central Store', 'Chennai', 'South'),
(2, 'Coimbatore Store', 'Coimbatore', 'South'),
(3, 'Bengaluru Store', 'Bengaluru', 'South'),
(4, 'Mumbai Store', 'Mumbai', 'West'),
(5, 'Pune Store', 'Pune', 'West');


-- EMPLOYEES

INSERT INTO employees VALUES
(1, 'Arjun', NULL, 1),
(2, 'Bala', 1, 1),
(3, 'Divya', 1, 2),
(4, 'Hari', 2, 3),
(5, 'Isha', 2, 4);


-- CUSTOMERS

INSERT INTO customers VALUES
(1, 'Ashwin', 'Chennai'),
(2, 'Rahul', 'Bangalore'),
(3, 'Priya', 'Hyderabad'),
(4, 'Sneha', 'Mumbai'),
(5, 'Karthik', 'Madurai');


-- PRODUCTS

INSERT INTO products VALUES
(1, 'Smartphone', 'Electronics'),
(2, 'Headphones', 'Electronics'),
(3, 'Office Chair', 'Furniture'),
(4, 'Smart Watch', 'Electronics');


-- SALES

INSERT INTO sales VALUES
(101, 1, 1, 2, '2026-11-01'),
(102, 2, 1, 3, '2026-11-02'),
(103, 1, 2, 3, '2026-11-03'),
(104, 3, 2, 4, '2026-11-04'),
(105, 4, 3, 2, '2026-11-05'),
(106, 5, 3, 4, '2026-11-06'),
(107, 2, 4, 5, '2026-11-07'),
(108, 3, 4, 5, '2026-11-08');


-- SALE ITEMS

INSERT INTO sale_items VALUES
(1, 101, 1, 10, 1000),
(2, 101, 2, 20, 100),

(3, 102, 1, 5, 1000),
(4, 102, 3, 10, 500),

(5, 103, 1, 10, 1000),
(6, 103, 2, 10, 100),

(7, 104, 3, 20, 500),
(8, 104, 4, 10, 200),

(9, 105, 1, 10, 1000),
(10, 105, 2, 10, 100),

(11, 106, 3, 10, 500),
(12, 106, 4, 10, 200),

(13, 107, 1, 10, 1000),
(14, 107, 2, 10, 100),

(15, 108, 3, 10, 500),
(16, 108, 4, 10, 200);


-- RETURNS

INSERT INTO returns VALUES
(1, 1, '2026-11-05', 2, 'Damaged'),
(2, 3, '2026-11-06', 1, 'Changed mind'),
(3, 5, '2026-11-07', 3, 'Damaged'),
(4, 7, '2026-11-08', 4, 'Defective'),
(5, 9, '2026-11-09', 2, 'Damaged'),
(6, 11, '2026-11-10', 1, 'Wrong item'),
(7, 13, '2026-11-11', 1, 'Changed mind'),
(8, 15, '2026-11-12', 2, 'Defective');


-- REFUNDS
-- Refund row 9 is an unallocated refund adjustment.
-- Its return_id and customer_id are NULL.
-- This is intentionally included to demonstrate the NOT IN NULL issue.

INSERT INTO refunds VALUES
(1, 1, 1, '2026-11-10', 1800),
(2, 2, 2, '2026-11-11', 900),
(3, 3, 1, '2026-11-12', 2700),
(4, 4, 3, '2026-11-13', 1800),
(5, 5, 4, '2026-11-14', 1800),
(6, 7, 2, '2026-11-16', 900),
(7, 8, 3, '2026-11-17', 900),
(8, NULL, NULL, '2026-11-30', 250);


-- ==========================================================
-- 3. TEN BUSINESS QUERIES
-- ==========================================================


-- QUERY 1:
-- PRODUCTS WITH A RETURN RATE ABOVE 10 PERCENT

SELECT
    p.product_id,
    p.product_name,
    SUM(si.quantity) AS units_sold,
    COALESCE(SUM(r.return_quantity), 0) AS units_returned,
    ROUND(
        COALESCE(SUM(r.return_quantity), 0)
        * 100.0 / SUM(si.quantity),
        2
    ) AS return_rate_percentage
FROM products p
INNER JOIN sale_items si
    ON p.product_id = si.product_id
LEFT JOIN returns r
    ON si.sale_item_id = r.sale_item_id
GROUP BY p.product_id, p.product_name
HAVING return_rate_percentage > 10
ORDER BY return_rate_percentage DESC;


-- QUERY 2:
-- CUSTOMERS WITH RETURNS BUT NO REFUND
-- CORRECT VERSION USING NOT EXISTS

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT r.return_id) AS total_returns
FROM customers c
INNER JOIN sales s
    ON c.customer_id = s.customer_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN returns r
    ON si.sale_item_id = r.sale_item_id
WHERE NOT EXISTS (
    SELECT 1
    FROM refunds rf
    WHERE rf.return_id = r.return_id
)
GROUP BY c.customer_id, c.customer_name
ORDER BY c.customer_id;


-- QUERY 3:
-- STORES WITH THE HIGHEST TOTAL REFUND VALUE

SELECT
    st.store_id,
    st.store_name,
    SUM(rf.refund_amount) AS total_refund_value
FROM stores st
INNER JOIN sales s
    ON st.store_id = s.store_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN returns r
    ON si.sale_item_id = r.sale_item_id
INNER JOIN refunds rf
    ON r.return_id = rf.return_id
GROUP BY st.store_id, st.store_name
HAVING SUM(rf.refund_amount) = (
    SELECT MAX(store_refund)
    FROM (
        SELECT
            s2.store_id,
            SUM(rf2.refund_amount) AS store_refund
        FROM sales s2
        INNER JOIN sale_items si2
            ON s2.sale_id = si2.sale_id
        INNER JOIN returns r2
            ON si2.sale_item_id = r2.sale_item_id
        INNER JOIN refunds rf2
            ON r2.return_id = rf2.return_id
        GROUP BY s2.store_id
    ) AS store_totals
);


-- QUERY 4:
-- EMPLOYEES AND THEIR MANAGERS
-- SELF JOIN

SELECT
    e.employee_id,
    e.employee_name,
    m.employee_name AS manager_name,
    st.store_name
FROM employees e
LEFT JOIN employees m
    ON e.manager_id = m.employee_id
INNER JOIN stores st
    ON e.store_id = st.store_id
ORDER BY e.employee_id;


-- QUERY 5:
-- DEMONSTRATE THE NULL PROBLEM WITH NOT IN
-- THIS QUERY INTENTIONALLY RETURNS NO ROWS BECAUSE
-- THE REFUNDS SUBQUERY CONTAINS A NULL CUSTOMER_ID.

SELECT
    c.customer_id,
    c.customer_name
FROM customers c
WHERE c.customer_id NOT IN (
    SELECT customer_id
    FROM refunds
);


-- QUERY 6:
-- CUSTOMERS WITH RETURNS BUT NO REFUND
-- NOT IN VERSION WITH NULL FILTER
-- This is another correct alternative to NOT EXISTS.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT r.return_id) AS total_returns
FROM customers c
INNER JOIN sales s
    ON c.customer_id = s.customer_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN returns r
    ON si.sale_item_id = r.sale_item_id
WHERE r.return_id NOT IN (
    SELECT rf.return_id
    FROM refunds rf
    WHERE rf.return_id IS NOT NULL
)
GROUP BY c.customer_id, c.customer_name
ORDER BY c.customer_id;


-- QUERY 7:
-- COMPARE EACH STORE'S REFUND VALUE WITH OTHER STORES
-- IN THE SAME REGION USING ANY AND ALL

WITH store_refunds AS (
    SELECT
        st.store_id,
        st.store_name,
        st.region,
        COALESCE(SUM(rf.refund_amount), 0) AS total_refund
    FROM stores st
    LEFT JOIN sales s
        ON st.store_id = s.store_id
    LEFT JOIN sale_items si
        ON s.sale_id = si.sale_id
    LEFT JOIN returns r
        ON si.sale_item_id = r.sale_item_id
    LEFT JOIN refunds rf
        ON r.return_id = rf.return_id
    GROUP BY st.store_id, st.store_name, st.region
)
SELECT
    sr.store_id,
    sr.store_name,
    sr.region,
    sr.total_refund,

    sr.total_refund > ANY (
        SELECT other_store.total_refund
        FROM store_refunds other_store
        WHERE other_store.region = sr.region
          AND other_store.store_id <> sr.store_id
    ) AS greater_than_any,

    sr.total_refund > ALL (
        SELECT other_store.total_refund
        FROM store_refunds other_store
        WHERE other_store.region = sr.region
          AND other_store.store_id <> sr.store_id
    ) AS greater_than_all

FROM store_refunds sr
ORDER BY sr.region, sr.store_id;


-- QUERY 8:
-- NESTED SUBQUERY 1:
-- CUSTOMERS WHOSE RETURN COUNT IS ABOVE THE
-- AVERAGE RETURN COUNT PER CUSTOMER

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(r.return_id) AS return_count
FROM customers c
INNER JOIN sales s
    ON c.customer_id = s.customer_id
INNER JOIN sale_items si
    ON s.sale_id = si.sale_id
INNER JOIN returns r
    ON si.sale_item_id = r.sale_item_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(r.return_id) > (
    SELECT AVG(customer_return_count)
    FROM (
        SELECT
            s2.customer_id,
            COUNT(r2.return_id) AS customer_return_count
        FROM sales s2
        INNER JOIN sale_items si2
            ON s2.sale_id = si2.sale_id
        INNER JOIN returns r2
            ON si2.sale_item_id = r2.sale_item_id
        GROUP BY s2.customer_id
    ) AS customer_returns
)
ORDER BY return_count DESC;


-- QUERY 9:
-- NESTED SUBQUERY 2:
-- STORES WHOSE REFUND VALUE IS ABOVE THE
-- AVERAGE REFUND VALUE ACROSS ALL STORES
-- Includes stores with zero refunds in the average.

SELECT
    st.store_id,
    st.store_name,
    COALESCE(SUM(rf.refund_amount), 0) AS total_refund
FROM stores st
LEFT JOIN sales s
    ON st.store_id = s.store_id
LEFT JOIN sale_items si
    ON s.sale_id = si.sale_id
LEFT JOIN returns r
    ON si.sale_item_id = r.sale_item_id
LEFT JOIN refunds rf
    ON r.return_id = rf.return_id
GROUP BY st.store_id, st.store_name
HAVING total_refund > (
    SELECT AVG(store_refund)
    FROM (
        SELECT
            st2.store_id,
            COALESCE(SUM(rf2.refund_amount), 0) AS store_refund
        FROM stores st2
        LEFT JOIN sales s2
            ON st2.store_id = s2.store_id
        LEFT JOIN sale_items si2
            ON s2.sale_id = si2.sale_id
        LEFT JOIN returns r2
            ON si2.sale_item_id = r2.sale_item_id
        LEFT JOIN refunds rf2
            ON r2.return_id = rf2.return_id
        GROUP BY st2.store_id
    ) AS store_averages
)
ORDER BY total_refund DESC;


-- QUERY 10:
-- STORE-WISE RETURN RATE
-- Includes stores without sales.

SELECT
    st.store_id,
    st.store_name,
    COALESCE(SUM(si.quantity), 0) AS units_sold,
    COALESCE(SUM(r.return_quantity), 0) AS units_returned,
    ROUND(
        COALESCE(SUM(r.return_quantity), 0) * 100.0
        / NULLIF(SUM(si.quantity), 0),
        2
    ) AS return_rate_percentage
FROM stores st
LEFT JOIN sales s
    ON st.store_id = s.store_id
LEFT JOIN sale_items si
    ON s.sale_id = si.sale_id
LEFT JOIN returns r
    ON si.sale_item_id = r.sale_item_id
GROUP BY st.store_id, st.store_name
ORDER BY st.store_id;