-- =====================================================
-- SET 2: INSURANCE POLICY REPORTING
-- MySQL Version: 8.4 LTS
-- =====================================================

-- 1. CREATE DATABASE

CREATE DATABASE IF NOT EXISTS insurance_reporting;
USE insurance_reporting;

-- Fixed report date for consistent results
SET @report_date = '2026-12-01';


-- =====================================================
-- 2. CREATE TABLES
-- =====================================================

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    city VARCHAR(100)
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL
);

CREATE TABLE agents (
    agent_id INT PRIMARY KEY,
    agent_name VARCHAR(100) NOT NULL
);

CREATE TABLE policies (
    policy_id INT PRIMARY KEY,
    policy_number VARCHAR(30) NOT NULL UNIQUE,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    agent_id INT NOT NULL,
    start_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    premium_amount DECIMAL(12,2) NOT NULL,
    policy_status VARCHAR(20) NOT NULL,

    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (agent_id) REFERENCES agents(agent_id)
);

CREATE TABLE claims (
    claim_id INT PRIMARY KEY,
    policy_id INT NOT NULL,
    claim_date DATE NOT NULL,
    claim_amount DECIMAL(12,2) NOT NULL,
    claim_status VARCHAR(30),

    FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

CREATE TABLE reporting_months (
    month_start DATE PRIMARY KEY
);


-- =====================================================
-- 3. INSERT SAMPLE DATA
-- =====================================================

-- CUSTOMERS

INSERT INTO customers VALUES
(1, 'Ashwin', '2006-01-20', 'Chennai'),
(2, 'Rahul', '1985-06-15', 'Bangalore'),
(3, 'Priya', '1995-03-10', 'Chennai'),
(4, 'Arun', '1970-08-20', 'Hyderabad'),
(5, 'Sneha', '2000-11-05', 'Coimbatore'),
(6, 'Karthik', '1960-02-01', 'Madurai');


-- PRODUCTS

INSERT INTO products VALUES
(1, 'Life Insurance'),
(2, 'Health Insurance'),
(3, 'Motor Insurance'),
(4, 'Travel Insurance');


-- AGENTS

INSERT INTO agents VALUES
(1, 'Vijay'),
(2, 'Meena'),
(3, 'Kavitha'),
(4, 'Suresh'),
(5, 'Priya');


-- POLICIES

INSERT INTO policies VALUES
(1001, 'POL-2026-1001', 1, 1, 1, '2026-01-01', '2026-12-10', 12000, 'ACTIVE'),
(1002, 'POL-2026-1002', 1, 2, 2, '2026-05-01', '2027-05-01', 8000, 'ACTIVE'),
(1003, 'POL-2026-1003', 2, 3, 1, '2026-11-02', '2026-12-20', 15000, 'ACTIVE'),
(1004, 'POL-2026-1004', 2, 1, 3, '2026-11-15', '2027-03-01', 20000, 'ACTIVE'),
(1005, 'POL-2026-1005', 3, 2, 2, '2026-11-20', '2026-12-31', 10000, 'ACTIVE'),
(1006, 'POL-2026-1006', 3, 4, 4, '2026-10-01', '2026-11-20', 5000, 'EXPIRED'),
(1007, 'POL-2026-1007', 4, 3, 5, '2026-12-01', '2027-01-15', 18000, 'ACTIVE'),
(1008, 'POL-2026-1008', 5, 2, 3, '2026-11-25', '2026-12-05', 9000, 'ACTIVE'),
(1009, 'POL-2026-1009', 6, 1, 1, '2026-09-10', '2027-08-01', 25000, 'ACTIVE'),
(1010, 'POL-2026-1010', 5, 4, 4, '2026-12-03', '2027-02-01', 4000, 'ACTIVE');


-- CLAIMS

INSERT INTO claims VALUES
(1, 1001, '2026-06-10', 9000, 'APPROVED'),
(2, 1003, '2026-11-10', 10000, 'APPROVED'),
(3, 1004, '2026-11-25', 5000, 'APPROVED'),
(4, 1005, '2026-11-28', 7000, 'APPROVED'),
(5, 1007, '2026-12-01', 15000, 'APPROVED'),
(6, 1009, '2026-10-10', 2000, 'APPROVED'),
(7, 1010, '2026-12-04', 1000, 'APPROVED');


-- REPORTING MONTHS

INSERT INTO reporting_months VALUES
('2026-10-01'),
('2026-11-01'),
('2026-12-01');


-- =====================================================
-- 4. REPORTING QUERIES
-- =====================================================


-- QUERY 1:
-- POLICIES EXPIRING IN THE NEXT 30 DAYS
-- Uses DATE_ADD, DATEDIFF, CONCAT and SUBSTRING.

SELECT
    p.policy_id,
    CONCAT(
        SUBSTRING(p.policy_number, 1, 3),
        '****',
        SUBSTRING(p.policy_number, -2)
    ) AS masked_policy_number,
    c.customer_name,
    pr.product_name,
    p.expiry_date,
    DATEDIFF(p.expiry_date, @report_date) AS days_remaining
FROM policies p
INNER JOIN customers c
    ON p.customer_id = c.customer_id
INNER JOIN products pr
    ON p.product_id = pr.product_id
WHERE p.policy_status = 'ACTIVE'
  AND p.start_date <= @report_date
  AND p.expiry_date BETWEEN @report_date
                        AND DATE_ADD(@report_date, INTERVAL 30 DAY)
ORDER BY p.expiry_date;


-- QUERY 2:
-- TOTAL PREMIUM PER PRODUCT

SELECT
    pr.product_name,
    SUM(p.premium_amount) AS total_premium
FROM products pr
INNER JOIN policies p
    ON pr.product_id = p.product_id
GROUP BY pr.product_id, pr.product_name
ORDER BY total_premium DESC;


-- QUERY 3:
-- CUSTOMERS WITH MORE THAN ONE ACTIVE POLICY

SELECT
    c.customer_id,
    UPPER(c.customer_name) AS customer_name,
    COUNT(p.policy_id) AS active_policy_count
FROM customers c
INNER JOIN policies p
    ON c.customer_id = p.customer_id
WHERE p.policy_status = 'ACTIVE'
  AND p.start_date <= @report_date
  AND p.expiry_date >= @report_date
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(p.policy_id) > 1
ORDER BY active_policy_count DESC, c.customer_id;


-- QUERY 4:
-- CLAIM RATIO PER PRODUCT
-- Claim ratio = Total claim amount / Total premium amount * 100
-- HAVING displays products whose claim ratio is above 60%.

SELECT
    pr.product_name,
    SUM(p.premium_amount) AS total_premium,
    SUM(COALESCE(ct.total_claim_amount, 0)) AS total_claim_amount,
    ROUND(
        SUM(COALESCE(ct.total_claim_amount, 0)) * 100 /
        SUM(p.premium_amount),
        2
    ) AS claim_ratio_percentage
FROM products pr
INNER JOIN policies p
    ON pr.product_id = p.product_id
LEFT JOIN (
    SELECT
        policy_id,
        SUM(claim_amount) AS total_claim_amount
    FROM claims
    GROUP BY policy_id
) ct
    ON p.policy_id = ct.policy_id
GROUP BY pr.product_id, pr.product_name
HAVING claim_ratio_percentage > 60
ORDER BY claim_ratio_percentage DESC;


-- QUERY 5:
-- POLICIES WITHOUT CLAIMS

SELECT
    p.policy_id,
    CONCAT(
        SUBSTRING(p.policy_number, 1, 3),
        '****',
        SUBSTRING(p.policy_number, -2)
    ) AS masked_policy_number,
    c.customer_name,
    pr.product_name,
    p.policy_status
FROM policies p
INNER JOIN customers c
    ON p.customer_id = c.customer_id
INNER JOIN products pr
    ON p.product_id = pr.product_id
LEFT JOIN claims cl
    ON p.policy_id = cl.policy_id
WHERE cl.claim_id IS NULL
ORDER BY p.policy_id;


-- QUERY 6:
-- AVERAGE PREMIUM BY AGE BAND
-- CASE assigns each customer to an age band.

SELECT
    CASE
        WHEN TIMESTAMPDIFF(YEAR, c.date_of_birth, @report_date)
             BETWEEN 18 AND 25 THEN '18-25'
        WHEN TIMESTAMPDIFF(YEAR, c.date_of_birth, @report_date)
             BETWEEN 26 AND 35 THEN '26-35'
        WHEN TIMESTAMPDIFF(YEAR, c.date_of_birth, @report_date)
             BETWEEN 36 AND 50 THEN '36-50'
        ELSE '51+'
    END AS age_band,
    ROUND(AVG(p.premium_amount), 2) AS average_premium
FROM customers c
INNER JOIN policies p
    ON c.customer_id = p.customer_id
GROUP BY age_band
ORDER BY MIN(TIMESTAMPDIFF(YEAR, c.date_of_birth, @report_date));


-- QUERY 7:
-- MONTHLY NEW POLICIES BY PRODUCT
-- CROSS JOIN creates every month and product combination.
-- LEFT JOIN keeps combinations even when no policies exist.

SELECT
    DATE_FORMAT(rm.month_start, '%M %Y') AS policy_month,
    pr.product_name,
    COUNT(p.policy_id) AS new_policy_count
FROM reporting_months rm
CROSS JOIN products pr
LEFT JOIN policies p
    ON p.product_id = pr.product_id
   AND p.start_date >= rm.month_start
   AND p.start_date < DATE_ADD(rm.month_start, INTERVAL 1 MONTH)
GROUP BY rm.month_start, pr.product_id, pr.product_name
ORDER BY rm.month_start, pr.product_id;


-- QUERY 8:
-- TOP 5 AGENTS BY TOTAL PREMIUM

SELECT
    a.agent_id,
    a.agent_name,
    COUNT(p.policy_id) AS policies_sold,
    SUM(p.premium_amount) AS total_premium
FROM agents a
INNER JOIN policies p
    ON a.agent_id = p.agent_id
GROUP BY a.agent_id, a.agent_name
ORDER BY total_premium DESC, a.agent_id
LIMIT 5;