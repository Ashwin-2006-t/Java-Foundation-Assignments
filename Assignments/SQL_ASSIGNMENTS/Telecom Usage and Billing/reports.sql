-- =====================================================
-- SET 3: TELECOM USAGE AND BILLING
-- MySQL Version: 8.4 LTS
-- Report Date: 01 December 2026
-- =====================================================

-- 1. CREATE DATABASE

CREATE DATABASE IF NOT EXISTS telecom_billing;
USE telecom_billing;

SET @report_date = '2026-12-01';


-- =====================================================
-- 2. CREATE TABLES
-- =====================================================

CREATE TABLE plans (
    plan_id INT PRIMARY KEY,
    plan_name VARCHAR(100) NOT NULL,
    data_limit_mb INT NOT NULL,
    monthly_fee DECIMAL(10,2) NOT NULL
);

CREATE TABLE subscribers (
    subscriber_id INT PRIMARY KEY,
    subscriber_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    circle VARCHAR(100) NOT NULL,
    plan_id INT NOT NULL,

    FOREIGN KEY (plan_id) REFERENCES plans(plan_id)
);

CREATE TABLE call_records (
    record_id INT PRIMARY KEY,
    subscriber_id INT NOT NULL,
    usage_date DATE NOT NULL,
    call_minutes INT NOT NULL,
    data_mb DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (subscriber_id) REFERENCES subscribers(subscriber_id)
);

CREATE TABLE invoices (
    invoice_id INT PRIMARY KEY,
    invoice_number VARCHAR(30) NOT NULL UNIQUE,
    subscriber_id INT NOT NULL,
    invoice_date DATE NOT NULL,
    due_date DATE NOT NULL,
    invoice_amount DECIMAL(10,2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL,

    FOREIGN KEY (subscriber_id) REFERENCES subscribers(subscriber_id)
);


-- =====================================================
-- 3. INSERT SAMPLE DATA
-- =====================================================

-- PLANS

INSERT INTO plans VALUES
(1, 'Basic', 1000, 499),
(2, 'Smart', 3000, 699),
(3, 'Premium', 5000, 999);


-- SUBSCRIBERS

INSERT INTO subscribers VALUES
(1, 'Ashwin', '9876500001', 'Chennai', 1),
(2, 'Rahul', '9876500002', 'Bangalore', 2),
(3, 'Priya', '9876500003', 'Hyderabad', 3),
(4, 'Arun', '9876500004', 'Chennai', 2),
(5, 'Sneha', '9876500005', 'Coimbatore', 1),
(6, 'Karthik', '9876500006', 'Madurai', 3);


-- CALL RECORDS

INSERT INTO call_records VALUES
(1, 1, '2026-11-01', 120, 500),
(2, 1, '2026-11-05', 80, 400),
(3, 1, '2026-11-10', 100, 300),

(4, 2, '2026-11-02', 200, 1000),
(5, 2, '2026-11-12', 150, 1200),

(6, 3, '2026-11-03', 300, 3000),
(7, 3, '2026-11-15', 250, 2500),

(8, 4, '2026-11-08', 100, 3100),

(9, 5, '2026-11-20', 50, 700);

-- Subscriber 6 intentionally has no usage records.


-- INVOICES

INSERT INTO invoices VALUES
(1, 'INV-2026-0001', 1, '2026-10-01', '2026-10-15', 500, 'UNPAID'),
(2, 'INV-2026-0002', 2, '2026-10-05', '2026-10-20', 700, 'PAID'),
(3, 'INV-2026-0003', 3, '2026-11-01', '2026-11-15', 1000, 'UNPAID'),
(4, 'INV-2026-0004', 4, '2026-11-10', '2026-11-25', 700, 'UNPAID'),
(5, 'INV-2026-0005', 5, '2026-11-15', '2026-11-30', 450, 'UNPAID'),
(6, 'INV-2026-0006', 1, '2026-11-01', '2026-11-15', 550, 'PAID'),
(7, 'INV-2026-0007', 2, '2026-11-20', '2026-12-05', 700, 'UNPAID');


-- =====================================================
-- 4. REPORTING QUERIES
-- =====================================================


-- QUERY 1:
-- TOTAL CALL MINUTES PER PLAN

SELECT
    p.plan_name,
    SUM(cr.call_minutes) AS total_call_minutes
FROM plans p
INNER JOIN subscribers s
    ON p.plan_id = s.plan_id
INNER JOIN call_records cr
    ON s.subscriber_id = cr.subscriber_id
GROUP BY p.plan_id, p.plan_name
ORDER BY total_call_minutes DESC;


-- QUERY 2:
-- SUBSCRIBERS EXCEEDING THEIR DATA LIMIT

SELECT
    s.subscriber_id,
    s.subscriber_name,
    p.plan_name,
    p.data_limit_mb,
    SUM(cr.data_mb) AS total_data_used_mb,
    SUM(cr.data_mb) - p.data_limit_mb AS excess_data_mb
FROM subscribers s
INNER JOIN plans p
    ON s.plan_id = p.plan_id
INNER JOIN call_records cr
    ON s.subscriber_id = cr.subscriber_id
GROUP BY
    s.subscriber_id,
    s.subscriber_name,
    p.plan_name,
    p.data_limit_mb
HAVING SUM(cr.data_mb) > p.data_limit_mb
ORDER BY excess_data_mb DESC;


-- QUERY 3:
-- MONTH-WISE REVENUE

SELECT
    DATE_FORMAT(invoice_date, '%M %Y') AS revenue_month,
    SUM(invoice_amount) AS total_revenue
FROM invoices
GROUP BY YEAR(invoice_date), MONTH(invoice_date),
         DATE_FORMAT(invoice_date, '%M %Y')
ORDER BY YEAR(invoice_date), MONTH(invoice_date);


-- QUERY 4:
-- INVOICES OVERDUE BY MORE THAN 15 DAYS
-- Uses DATEDIFF(), CONCAT() and SUBSTRING().

SELECT
    i.invoice_id,
    CONCAT(
        SUBSTRING(i.invoice_number, 1, 3),
        '-****-',
        SUBSTRING(i.invoice_number, -4)
    ) AS masked_invoice_number,
    s.subscriber_name,
    i.invoice_date,
    i.due_date,
    DATEDIFF(@report_date, i.due_date) AS overdue_days,
    i.invoice_amount,
    i.payment_status
FROM invoices i
INNER JOIN subscribers s
    ON i.subscriber_id = s.subscriber_id
WHERE i.payment_status = 'UNPAID'
  AND i.due_date < @report_date
  AND DATEDIFF(@report_date, i.due_date) > 15
ORDER BY overdue_days DESC;


-- QUERY 5:
-- SUBSCRIBERS WITH NO USAGE
-- Also demonstrates NULL behaviour in SUM() and AVG().
-- COALESCE() replaces NULL aggregate results with zero.

SELECT
    s.subscriber_id,
    s.subscriber_name,
    COUNT(cr.record_id) AS usage_records,
    SUM(cr.data_mb) AS raw_total_data_mb,
    AVG(cr.data_mb) AS raw_average_data_mb,
    COALESCE(SUM(cr.data_mb), 0) AS corrected_total_data_mb,
    COALESCE(AVG(cr.data_mb), 0) AS corrected_average_data_mb,
    CASE
        WHEN COUNT(cr.record_id) = 0 THEN 'NO USAGE'
        ELSE 'HAS USAGE'
    END AS usage_status
FROM subscribers s
LEFT JOIN call_records cr
    ON s.subscriber_id = cr.subscriber_id
GROUP BY s.subscriber_id, s.subscriber_name
ORDER BY s.subscriber_id;


-- QUERY 6:
-- ARPU BY CIRCLE
-- ARPU = Total Revenue / Number of Subscribers

SELECT
    s.circle,
    SUM(i.invoice_amount) AS total_revenue,
    COUNT(DISTINCT s.subscriber_id) AS total_subscribers,
    ROUND(
        SUM(i.invoice_amount) /
        COUNT(DISTINCT s.subscriber_id),
        2
    ) AS arpu
FROM subscribers s
INNER JOIN invoices i
    ON s.subscriber_id = i.subscriber_id
GROUP BY s.circle
ORDER BY arpu DESC;


-- QUERY 7:
-- PLAN POPULARITY

SELECT
    p.plan_name,
    COUNT(s.subscriber_id) AS subscriber_count
FROM plans p
LEFT JOIN subscribers s
    ON p.plan_id = s.plan_id
GROUP BY p.plan_id, p.plan_name
ORDER BY subscriber_count DESC, p.plan_id;


-- QUERY 8:
-- TOP 10 DATA CONSUMERS

SELECT
    s.subscriber_id,
    s.subscriber_name,
    s.circle,
    p.plan_name,
    SUM(cr.data_mb) AS total_data_used_mb
FROM subscribers s
INNER JOIN plans p
    ON s.plan_id = p.plan_id
INNER JOIN call_records cr
    ON s.subscriber_id = cr.subscriber_id
GROUP BY
    s.subscriber_id,
    s.subscriber_name,
    s.circle,
    p.plan_name
ORDER BY total_data_used_mb DESC
LIMIT 10;


-- QUERY 9:
-- REVENUE PER PLAN AND CIRCLE
-- Additional requirement: JOIN + GROUP BY + aggregate.

SELECT
    p.plan_name,
    s.circle,
    SUM(i.invoice_amount) AS total_revenue,
    COUNT(i.invoice_id) AS invoice_count
FROM plans p
INNER JOIN subscribers s
    ON p.plan_id = s.plan_id
INNER JOIN invoices i
    ON s.subscriber_id = i.subscriber_id
GROUP BY p.plan_id, p.plan_name, s.circle
ORDER BY p.plan_name, total_revenue DESC;