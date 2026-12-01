
-- ============================================
-- views.sql
-- Set 2: Insurance Premium Processing
-- ============================================

CREATE DATABASE IF NOT EXISTS insurance_premium_processing;
USE insurance_premium_processing;

-- Drop tables in foreign-key dependency order
DROP VIEW IF EXISTS vw_policy_due;

DROP TABLE IF EXISTS lapse_log;
DROP TABLE IF EXISTS policy_audit;
DROP TABLE IF EXISTS claims;
DROP TABLE IF EXISTS policies;
DROP TABLE IF EXISTS customers;

-- 1. Customers
CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150),
    phone VARCHAR(20),
    date_of_birth DATE,
    city VARCHAR(80)
);

-- 2. Policies
CREATE TABLE policies (
    policy_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    policy_number VARCHAR(30) NOT NULL UNIQUE,
    policy_type VARCHAR(50) NOT NULL,
    coverage_amount DECIMAL(12,2) NOT NULL,
    base_premium DECIMAL(10,2) NOT NULL,
    renewal_date DATE NOT NULL,
    premium_due_date DATE NOT NULL,
    premium_paid BOOLEAN DEFAULT FALSE,
    policy_status ENUM('ACTIVE', 'LAPSED', 'CANCELLED') DEFAULT 'ACTIVE',
    last_paid_date DATE,
    CONSTRAINT fk_policy_customer
        FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- 3. Claims
CREATE TABLE claims (
    claim_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    claim_date DATE NOT NULL,
    claim_amount DECIMAL(10,2) NOT NULL,
    claim_status ENUM('PENDING', 'APPROVED', 'REJECTED') NOT NULL,
    CONSTRAINT fk_claim_policy
        FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

-- 4. Policy renewal audit
CREATE TABLE policy_audit (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    old_premium DECIMAL(10,2),
    new_premium DECIMAL(10,2),
    old_renewal_date DATE,
    new_renewal_date DATE,
    action_type VARCHAR(50) NOT NULL,
    action_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(255),
    CONSTRAINT fk_audit_policy
        FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

-- 5. Lapse log
CREATE TABLE lapse_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    previous_status VARCHAR(20),
    new_status VARCHAR(20),
    logged_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    log_message VARCHAR(255),
    CONSTRAINT fk_lapse_policy
        FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

-- ============================================
-- Sample data
-- ============================================

INSERT INTO customers
(customer_id, customer_name, email, phone, date_of_birth, city)
VALUES
(1, 'Ashwin', 'ashwin@example.com', '9876543210', '2006-01-20', 'Chennai'),
(2, 'Rahul', 'rahul@example.com', '9876543211', '2003-05-12', 'Bengaluru'),
(3, 'Priya', 'priya@example.com', '9876543212', '2001-08-15', 'Coimbatore'),
(4, 'Sneha', 'sneha@example.com', '9876543213', '2002-11-22', 'Chennai');

INSERT INTO policies
(policy_id, customer_id, policy_number, policy_type,
 coverage_amount, base_premium, renewal_date, premium_due_date,
 premium_paid, policy_status, last_paid_date)
VALUES
(1, 1, 'POL1001', 'HEALTH', 500000, 12000,
 DATE_ADD(CURDATE(), INTERVAL 15 DAY),
 DATE_ADD(CURDATE(), INTERVAL 15 DAY),
 FALSE, 'ACTIVE', DATE_SUB(CURDATE(), INTERVAL 350 DAY)),

(2, 2, 'POL1002', 'LIFE', 1000000, 18000,
 DATE_ADD(CURDATE(), INTERVAL 45 DAY),
 DATE_ADD(CURDATE(), INTERVAL 45 DAY),
 FALSE, 'ACTIVE', DATE_SUB(CURDATE(), INTERVAL 320 DAY)),

(3, 3, 'POL1003', 'VEHICLE', 300000, 8000,
 DATE_SUB(CURDATE(), INTERVAL 10 DAY),
 DATE_SUB(CURDATE(), INTERVAL 10 DAY),
 FALSE, 'ACTIVE', DATE_SUB(CURDATE(), INTERVAL 400 DAY)),

(4, 4, 'POL1004', 'HEALTH', 700000, 15000,
 DATE_ADD(CURDATE(), INTERVAL 20 DAY),
 DATE_ADD(CURDATE(), INTERVAL 20 DAY),
 FALSE, 'ACTIVE', DATE_SUB(CURDATE(), INTERVAL 345 DAY)),

(5, 1, 'POL1005', 'LIFE', 800000, 16000,
 DATE_ADD(CURDATE(), INTERVAL 5 DAY),
 DATE_ADD(CURDATE(), INTERVAL 5 DAY),
 TRUE, 'ACTIVE', CURDATE());

INSERT INTO claims
(claim_id, policy_id, claim_date, claim_amount, claim_status)
VALUES
(1, 1, DATE_SUB(CURDATE(), INTERVAL 20 DAY), 25000, 'PENDING'),
(2, 2, DATE_SUB(CURDATE(), INTERVAL 60 DAY), 10000, 'REJECTED'),
(3, 4, DATE_SUB(CURDATE(), INTERVAL 90 DAY), 15000, 'APPROVED');

-- ============================================
-- View: policies due in the next 30 days
-- Sensitive customer fields are not exposed.
-- ============================================

CREATE OR REPLACE VIEW vw_policy_due AS
SELECT
    p.policy_id,
    p.policy_number,
    p.policy_type,
    c.customer_id,
    c.customer_name,
    c.city,
    p.coverage_amount,
    p.base_premium,
    p.renewal_date,
    p.policy_status
FROM policies p
JOIN customers c
    ON p.customer_id = c.customer_id
WHERE p.renewal_date BETWEEN CURDATE()
                         AND DATE_ADD(CURDATE(), INTERVAL 30 DAY);

-- View output
SELECT * FROM vw_policy_due
ORDER BY renewal_date;
