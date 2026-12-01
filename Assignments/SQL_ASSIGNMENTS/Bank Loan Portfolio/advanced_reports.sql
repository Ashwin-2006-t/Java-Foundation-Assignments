-- =====================================================
-- SET 2: BANK LOAN PORTFOLIO
-- MySQL Version: 8.4 LTS
-- Report Date: 01 December 2026
-- =====================================================

-- 1. CREATE DATABASE

CREATE DATABASE IF NOT EXISTS bank_loan_portfolio;
USE bank_loan_portfolio;

SET @report_date = '2026-12-01';


-- =====================================================
-- 2. CREATE TABLES
-- =====================================================

CREATE TABLE branches (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL
);

CREATE TABLE loans (
    loan_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    branch_id INT NOT NULL,
    loan_amount DECIMAL(12,2) NOT NULL,
    first_due_date DATE NOT NULL,
    instalment_amount DECIMAL(10,2) NOT NULL,
    total_instalments INT NOT NULL,

    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

CREATE TABLE repayments (
    repayment_id INT PRIMARY KEY,
    loan_id INT NOT NULL,
    repayment_date DATE NOT NULL,
    repayment_amount DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
);

CREATE TABLE guarantors (
    guarantor_id INT PRIMARY KEY,
    loan_id INT NOT NULL,
    guarantor_customer_id INT NOT NULL,

    FOREIGN KEY (loan_id) REFERENCES loans(loan_id),
    FOREIGN KEY (guarantor_customer_id) REFERENCES customers(customer_id)
);


-- =====================================================
-- 3. INSERT SAMPLE DATA
-- =====================================================

-- BRANCHES

INSERT INTO branches VALUES
(1, 'Chennai Main Branch', 'Chennai'),
(2, 'Bangalore Branch', 'Bangalore'),
(3, 'Hyderabad Branch', 'Hyderabad'),
(4, 'Mumbai Branch', 'Mumbai');


-- CUSTOMERS

INSERT INTO customers VALUES
(1, 'Ashwin', 'Chennai'),
(2, 'Rahul', 'Bangalore'),
(3, 'Priya', 'Hyderabad'),
(4, 'Sneha', 'Mumbai'),
(5, 'Karthik', 'Madurai'),
(6, 'Meena', 'Chennai');


-- LOANS

INSERT INTO loans VALUES
(101, 1, 1, 500000, '2026-01-01', 10000, 24),
(102, 1, 2, 300000, '2026-06-01', 8000, 24),
(103, 2, 1, 200000, '2026-08-01', 5000, 24),
(104, 3, 2, 800000, '2026-02-01', 20000, 36),
(105, 4, 3, 150000, '2026-10-01', 5000, 24),
(106, 5, 3, 400000, '2026-01-01', 12000, 36),
(107, 6, 1, 100000, '2026-11-01', 4000, 12);

-- Branch 4 intentionally has no loans.


-- REPAYMENTS

INSERT INTO repayments VALUES
(1, 101, '2026-09-01', 10000),
(2, 101, '2026-10-01', 10000),
(3, 101, '2026-11-01', 10000),

(4, 102, '2026-08-01', 8000),

(5, 103, '2026-11-01', 5000),

(6, 104, '2026-07-01', 20000),

(7, 105, '2026-11-15', 5000),

(8, 106, '2026-09-15', 12000),
(9, 106, '2026-11-15', 12000);

-- Loan 107 intentionally has no repayments.


-- GUARANTORS

INSERT INTO guarantors VALUES
(1, 101, 2),
(2, 102, 1),
(3, 103, 3),
(4, 104, 1),
(5, 105, 5),
(6, 106, 3),
(7, 107, 6);


-- =====================================================
-- 4. TEN BUSINESS QUERIES
-- =====================================================


-- QUERY 1:
-- LOANS OVERDUE BY MORE THAN THREE INSTALMENTS
--
-- Due instalments are calculated from the first due date
-- through the report date, assuming monthly instalments.
-- Overdue instalments = Due instalments - Repayments made.

SELECT
    l.loan_id,
    c.customer_name,
    b.branch_name,
    l.loan_amount,
    TIMESTAMPDIFF(
        MONTH,
        l.first_due_date,
        @report_date
    ) + 1 AS due_instalments,
    COUNT(r.repayment_id) AS paid_instalments,
    (
        TIMESTAMPDIFF(
            MONTH,
            l.first_due_date,
            @report_date
        ) + 1 - COUNT(r.repayment_id)
    ) AS overdue_instalments
FROM loans l
INNER JOIN customers c
    ON l.customer_id = c.customer_id
INNER JOIN branches b
    ON l.branch_id = b.branch_id
LEFT JOIN repayments r
    ON l.loan_id = r.loan_id
WHERE l.first_due_date <= @report_date
GROUP BY
    l.loan_id,
    c.customer_name,
    b.branch_name,
    l.loan_amount,
    l.first_due_date
HAVING overdue_instalments > 3
ORDER BY overdue_instalments DESC;


-- QUERY 2:
-- CUSTOMERS WITH LOANS IN MORE THAN ONE BRANCH

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT l.branch_id) AS branch_count,
    GROUP_CONCAT(
        DISTINCT b.branch_name
        ORDER BY b.branch_name
        SEPARATOR ', '
    ) AS branches
FROM customers c
INNER JOIN loans l
    ON c.customer_id = l.customer_id
INNER JOIN branches b
    ON l.branch_id = b.branch_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(DISTINCT l.branch_id) > 1
ORDER BY branch_count DESC;


-- QUERY 3:
-- GUARANTORS WHO ARE ALSO BORROWERS
-- SELF JOIN on customers.

SELECT DISTINCT
    g_customer.customer_id,
    g_customer.customer_name AS guarantor_name,
    borrower.customer_name AS borrower_name,
    l.loan_id
FROM guarantors g
INNER JOIN customers g_customer
    ON g.guarantor_customer_id = g_customer.customer_id
INNER JOIN loans l
    ON g.loan_id = l.loan_id
INNER JOIN customers borrower
    ON l.customer_id = borrower.customer_id
WHERE EXISTS (
    SELECT 1
    FROM loans borrower_loan
    WHERE borrower_loan.customer_id = g_customer.customer_id
)
ORDER BY g_customer.customer_id, l.loan_id;


-- QUERY 4:
-- BRANCHES WITH NO LOANS

SELECT
    b.branch_id,
    b.branch_name,
    b.city
FROM branches b
LEFT JOIN loans l
    ON b.branch_id = l.branch_id
WHERE l.loan_id IS NULL;


-- QUERY 5:
-- CUSTOMERS WHOSE TOTAL LOAN EXPOSURE EXCEEDS
-- THEIR BRANCH'S AVERAGE CUSTOMER EXPOSURE
-- CORRELATED SUBQUERY VERSION

SELECT
    c.customer_id,
    c.customer_name,
    b.branch_name,
    SUM(l.loan_amount) AS total_loan_exposure,
    (
        SELECT AVG(branch_customer.total_exposure)
        FROM (
            SELECT
                branch_id,
                customer_id,
                SUM(loan_amount) AS total_exposure
            FROM loans
            GROUP BY branch_id, customer_id
        ) AS branch_customer
        WHERE branch_customer.branch_id = l.branch_id
    ) AS branch_average_exposure
FROM customers c
INNER JOIN loans l
    ON c.customer_id = l.customer_id
INNER JOIN branches b
    ON l.branch_id = b.branch_id
GROUP BY
    c.customer_id,
    c.customer_name,
    b.branch_id,
    b.branch_name
HAVING total_loan_exposure > branch_average_exposure
ORDER BY b.branch_id;


-- QUERY 6:
-- SAME BUSINESS REQUIREMENT USING UNCORRELATED
-- SUBQUERIES / DERIVED TABLES

WITH customer_exposure AS (
    SELECT
        branch_id,
        customer_id,
        SUM(loan_amount) AS total_exposure
    FROM loans
    GROUP BY branch_id, customer_id
),
branch_average AS (
    SELECT
        branch_id,
        AVG(total_exposure) AS average_exposure
    FROM customer_exposure
    GROUP BY branch_id
)
SELECT
    ce.customer_id,
    c.customer_name,
    b.branch_name,
    ce.total_exposure,
    ba.average_exposure
FROM customer_exposure ce
INNER JOIN customers c
    ON ce.customer_id = c.customer_id
INNER JOIN branches b
    ON ce.branch_id = b.branch_id
INNER JOIN branch_average ba
    ON ce.branch_id = ba.branch_id
WHERE ce.total_exposure > ba.average_exposure
ORDER BY ce.branch_id;


-- QUERY 7:
-- CUSTOMERS WITH A LOAN BUT NO REPAYMENT
-- IN THE LAST 60 DAYS
-- Uses EXISTS and NOT EXISTS.

SELECT
    c.customer_id,
    c.customer_name
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM loans l
    WHERE l.customer_id = c.customer_id
)
AND NOT EXISTS (
    SELECT 1
    FROM loans l
    INNER JOIN repayments r
        ON l.loan_id = r.loan_id
    WHERE l.customer_id = c.customer_id
      AND r.repayment_date >= DATE_SUB(
          @report_date,
          INTERVAL 60 DAY
      )
      AND r.repayment_date <= @report_date
)
ORDER BY c.customer_id;


-- QUERY 8:
-- BRANCHES WHOSE HIGHEST LOAN IS GREATER THAN
-- THE AVERAGE OF ALL BRANCH MAXIMUM LOANS
-- NESTED SUBQUERY

SELECT
    b.branch_id,
    b.branch_name,
    MAX(l.loan_amount) AS highest_loan_amount
FROM branches b
INNER JOIN loans l
    ON b.branch_id = l.branch_id
GROUP BY b.branch_id, b.branch_name
HAVING MAX(l.loan_amount) > (
    SELECT AVG(branch_maximum)
    FROM (
        SELECT
            branch_id,
            MAX(loan_amount) AS branch_maximum
        FROM loans
        GROUP BY branch_id
    ) AS branch_maximums
)
ORDER BY highest_loan_amount DESC;


-- QUERY 9:
-- LOAN-WISE REPAYMENT SUMMARY AND OUTSTANDING AMOUNT

SELECT
    l.loan_id,
    c.customer_name,
    l.loan_amount,
    COALESCE(SUM(r.repayment_amount), 0) AS total_repaid,
    l.loan_amount -
        COALESCE(SUM(r.repayment_amount), 0) AS outstanding_amount,
    COUNT(r.repayment_id) AS repayment_count
FROM loans l
INNER JOIN customers c
    ON l.customer_id = c.customer_id
LEFT JOIN repayments r
    ON l.loan_id = r.loan_id
GROUP BY
    l.loan_id,
    c.customer_name,
    l.loan_amount
ORDER BY l.loan_id;


-- QUERY 10:
-- BRANCH-WISE LOAN PORTFOLIO SUMMARY
-- Includes branches without loans.

SELECT
    b.branch_id,
    b.branch_name,
    COUNT(l.loan_id) AS total_loans,
    COUNT(DISTINCT l.customer_id) AS total_borrowers,
    COALESCE(SUM(l.loan_amount), 0) AS total_loan_exposure
FROM branches b
LEFT JOIN loans l
    ON b.branch_id = l.branch_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;