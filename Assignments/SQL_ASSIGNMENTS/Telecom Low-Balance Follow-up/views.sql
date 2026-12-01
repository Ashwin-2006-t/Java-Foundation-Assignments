
-- ============================================
-- views.sql
-- Set 3: Telecom Low-Balance Follow-up
-- ============================================

CREATE DATABASE IF NOT EXISTS telecom_low_balance;
USE telecom_low_balance;

-- Drop existing objects in dependency order
DROP VIEW IF EXISTS vw_recharge_summary;
DROP VIEW IF EXISTS vw_prepaid_subscribers;

DROP TABLE IF EXISTS low_balance_notifications;
DROP TABLE IF EXISTS recharge_history;
DROP TABLE IF EXISTS recharge_plans;
DROP TABLE IF EXISTS subscribers;

-- ============================================
-- 1. Subscribers table
-- ============================================

CREATE TABLE subscribers (
    subscriber_id INT PRIMARY KEY AUTO_INCREMENT,
    subscriber_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(15) NOT NULL UNIQUE,
    email VARCHAR(150),
    subscriber_type ENUM('PREPAID', 'POSTPAID') NOT NULL,
    current_balance DECIMAL(10,2) DEFAULT 0,
    validity_expiry DATE,
    subscriber_status ENUM('ACTIVE', 'INACTIVE') DEFAULT 'ACTIVE'
);

-- ============================================
-- 2. Recharge plans table
-- ============================================

CREATE TABLE recharge_plans (
    plan_id INT PRIMARY KEY AUTO_INCREMENT,
    plan_name VARCHAR(100) NOT NULL,
    recharge_amount DECIMAL(10,2) NOT NULL,
    validity_days INT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE
);

-- ============================================
-- 3. Recharge history table
-- ============================================

CREATE TABLE recharge_history (
    recharge_id INT PRIMARY KEY AUTO_INCREMENT,
    subscriber_id INT NOT NULL,
    plan_id INT NOT NULL,
    recharge_amount DECIMAL(10,2) NOT NULL,
    balance_before DECIMAL(10,2) NOT NULL,
    balance_after DECIMAL(10,2) NOT NULL,
    recharge_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_recharge_subscriber
        FOREIGN KEY (subscriber_id)
        REFERENCES subscribers(subscriber_id),

    CONSTRAINT fk_recharge_plan
        FOREIGN KEY (plan_id)
        REFERENCES recharge_plans(plan_id)
);

-- ============================================
-- 4. Low-balance notification table
-- ============================================

CREATE TABLE low_balance_notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    subscriber_id INT NOT NULL,
    notification_message VARCHAR(255) NOT NULL,
    notification_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_notification_subscriber
        FOREIGN KEY (subscriber_id)
        REFERENCES subscribers(subscriber_id)
);

-- ============================================
-- 5. Sample subscribers
-- ============================================

INSERT INTO subscribers
(subscriber_id, subscriber_name, phone_number, email,
 subscriber_type, current_balance, validity_expiry, subscriber_status)
VALUES
(1, 'Ashwin', '9000000001', 'ashwin@example.com',
 'PREPAID', 25.00, DATE_ADD(CURDATE(), INTERVAL 15 DAY), 'ACTIVE'),

(2, 'Rahul', '9000000002', 'rahul@example.com',
 'PREPAID', 120.00, DATE_ADD(CURDATE(), INTERVAL 30 DAY), 'ACTIVE'),

(3, 'Priya', '9000000003', 'priya@example.com',
 'PREPAID', 40.00, DATE_SUB(CURDATE(), INTERVAL 5 DAY), 'ACTIVE'),

(4, 'Sneha', '9000000004', 'sneha@example.com',
 'POSTPAID', 500.00, NULL, 'ACTIVE'),

(5, 'Karthik', '9000000005', 'karthik@example.com',
 'PREPAID', 10.00, DATE_ADD(CURDATE(), INTERVAL 7 DAY), 'ACTIVE'),

(6, 'Divya', '9000000006', 'divya@example.com',
 'POSTPAID', 700.00, NULL, 'ACTIVE');

-- ============================================
-- 6. Sample recharge plans
-- ============================================

INSERT INTO recharge_plans
(plan_id, plan_name, recharge_amount, validity_days, is_active)
VALUES
(1, 'Basic Plan', 100.00, 28, TRUE),
(2, 'Standard Plan', 199.00, 56, TRUE),
(3, 'Premium Plan', 299.00, 84, TRUE),
(4, 'Inactive Plan', 50.00, 14, FALSE);

-- ============================================
-- VIEW 1: Prepaid subscribers
-- Hides postpaid users and sensitive columns.
-- ============================================

CREATE OR REPLACE VIEW vw_prepaid_subscribers AS
SELECT
    subscriber_id,
    subscriber_name,
    current_balance,
    validity_expiry,
    subscriber_status
FROM subscribers
WHERE subscriber_type = 'PREPAID';

-- ============================================
-- VIEW 2: Recharge summary
-- Shows recharge information without
-- subscriber phone number or email.
-- ============================================

CREATE OR REPLACE VIEW vw_recharge_summary AS
SELECT
    rh.recharge_id,
    s.subscriber_id,
    s.subscriber_name,
    rp.plan_name,
    rh.recharge_amount,
    rh.balance_before,
    rh.balance_after,
    rh.recharge_date
FROM recharge_history rh
JOIN subscribers s
    ON rh.subscriber_id = s.subscriber_id
JOIN recharge_plans rp
    ON rh.plan_id = rp.plan_id;

-- ============================================
-- Test the views
-- ============================================

SELECT *
FROM vw_prepaid_subscribers
ORDER BY subscriber_id;

SELECT *
FROM vw_recharge_summary
ORDER BY recharge_id;
