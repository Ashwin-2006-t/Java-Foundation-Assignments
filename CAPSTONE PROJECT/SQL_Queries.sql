-- ============================================================
-- PROJECT: FinOps Cloud Cost Optimization Model
-- FILE: FinOps_Sample_Data_Inserts.sql
-- USERS: Ashwin T, Murildharan, Ajith, Aryasudhan
-- ============================================================

USE FinOps_Cloud_Cost_Optimization_Model;

-- Allow NULL for unresolved recommendations
ALTER TABLE recommendation
MODIFY resolved_at DATE NULL;

-- ============================================================
-- 1. APPLICATION_USER
-- ============================================================

INSERT INTO application_user
(user_id, user_name, email, password, role)
VALUES
(1, 'Ashwin T', 'ashwin@company.com', 'sample_hash_1', 'FinOps Analyst'),
(2, 'Murildharan', 'murildharan@company.com', 'sample_hash_2', 'Team Owner'),
(3, 'Ajith', 'ajith@company.com', 'sample_hash_3', 'Team Owner'),
(4, 'Aryasudhan', 'aryasudhan@company.com', 'sample_hash_4', 'Team Owner');

-- ============================================================
-- 2. CLOUD_ACCOUNT
-- ============================================================

INSERT INTO cloud_account
(account_id, provider, account_name)
VALUES
(1, 'AWS', 'Company AWS Production Account'),
(2, 'Azure', 'Company Azure Development Account');

-- ============================================================
-- 3. TEAM
-- ============================================================

INSERT INTO team
(team_id, team_name, owner_user_id)
VALUES
(1, 'Development Team', 2),
(2, 'Testing Team', 3),
(3, 'Data Team', 4);

-- ============================================================
-- 4. CLOUD_RESOURCE
-- ============================================================

INSERT INTO cloud_resource
(resource_id, resource_uid, resource_name, resource_type, region, status, account_id)
VALUES
(1, 'i-aws-1001', 'Development Server', 'EC2', 'ap-south-1', 'RUNNING', 1),
(2, 'i-aws-1002', 'Testing Server', 'EC2', 'ap-south-1', 'RUNNING', 1),
(3, 'db-aws-1003', 'Production Database', 'RDS', 'ap-south-1', 'RUNNING', 1),
(4, 'vm-az-1004', 'Data Processing VM', 'Virtual Machine', 'Central India', 'RUNNING', 2);

-- ============================================================
-- 5. TAG_KEY
-- ============================================================

INSERT INTO tag_key
(tag_key_id, key_name)
VALUES
(1, 'Team'),
(2, 'Environment'),
(3, 'Project');

-- ============================================================
-- 6. TAG_VALUE
-- ============================================================

INSERT INTO tag_value
(tag_value_id, value_name, tag_key_id)
VALUES
(1, 'Development Team', 1),
(2, 'Testing Team', 1),
(3, 'Data Team', 1),
(4, 'Production', 2),
(5, 'Testing', 2),
(6, 'Development', 2),
(7, 'FinOps Project', 3),
(8, 'Internal Project', 3);

-- ============================================================
-- 7. RESOURCE_TAG
-- ============================================================

INSERT INTO resource_tag
(resource_tag_id, resource_id, tag_value_id)
VALUES
(1, 1, 1), (2, 1, 6), (3, 1, 7),
(4, 2, 2), (5, 2, 5), (6, 2, 8),
(7, 3, 3), (8, 3, 4), (9, 3, 7),
(10, 4, 3), (11, 4, 6), (12, 4, 8);

-- ============================================================
-- 8. TEAM_TAG_MAPPING
-- ============================================================

INSERT INTO team_tag_mapping
(mapping_id, team_id, tag_value_id)
VALUES
(1, 1, 1),
(2, 2, 2),
(3, 3, 3);

-- ============================================================
-- 9. DAILY_RESOURCE_COST
-- ============================================================

INSERT INTO daily_resource_cost
(cost_id, cost_date, daily_cost, avg_utilization, resource_id)
VALUES
(1, '2026-11-23', 500.00, 75.00, 1),
(2, '2026-11-24', 520.00, 70.00, 1),
(3, '2026-11-23', 700.00, 15.00, 2),
(4, '2026-11-24', 710.00, 12.00, 2),
(5, '2026-11-23', 1200.00, 85.00, 3),
(6, '2026-11-24', 1250.00, 90.00, 3),
(7, '2026-11-23', 400.00, 25.00, 4),
(8, '2026-11-24', 420.00, 20.00, 4);

-- ============================================================
-- 10. TEAM_BUDGET
-- ============================================================

INSERT INTO team_budget
(budget_id, start_date, end_date, budget_amount, team_id)
VALUES
(1, '2026-11-01', '2026-11-30', 30000.00, 1),
(2, '2026-11-01', '2026-11-30', 15000.00, 2),
(3, '2026-11-01', '2026-11-30', 20000.00, 3);

-- ============================================================
-- 11. BUDGET_ALERT
-- ============================================================

INSERT INTO budget_alert
(alert_id, threshold_percentage, actual_spend, alert_message, alert_status, created_at, budget_id)
VALUES
(1, 50.00, 16000.00, 'Development Team has crossed 50 percent of its budget', 'NEW', '2026-11-24', 1),
(2, 80.00, 25000.00, 'Development Team has crossed 80 percent of its budget', 'ACKNOWLEDGED', '2026-11-25', 1),
(3, 50.00, 8000.00, 'Testing Team has crossed 50 percent of its budget', 'NEW', '2026-11-24', 2),
(4, 50.00, 11000.00, 'Data Team has crossed 50 percent of its budget', 'RESOLVED', '2026-11-25', 3);

-- ============================================================
-- 12. RECOMMENDATION
-- ============================================================

INSERT INTO recommendation
(recommendation_id, recommendation_type, description, estimated_monthly_savings, status, created_at, resolved_at, resource_id)
VALUES
(1, 'DOWNSIZE', 'Consider reducing the testing server size due to low utilisation', 3000.00, 'PENDING', '2026-11-24', NULL, 2),
(2, 'STOP_IDLE', 'Stop the development server during non-working hours', 2000.00, 'IN_PROGRESS', '2026-11-24', NULL, 1),
(3, 'STORAGE_OPTIMIZATION', 'Move infrequently accessed database backups to cheaper storage', 1500.00, 'COMPLETED', '2026-11-20', '2026-11-25', 3),
(4, 'DOWNSIZE', 'Review the data processing VM size to reduce cloud spending', 2500.00, 'PENDING', '2026-11-25', NULL, 4);

-- ============================================================
-- 13. SIGN UP PROCEDURE
-- ============================================================

DROP PROCEDURE IF EXISTS signup_user;

DELIMITER $$

CREATE PROCEDURE signup_user(
    IN p_user_name VARCHAR(255),
    IN p_email VARCHAR(255),
    IN p_password VARCHAR(255)
)
BEGIN
    IF EXISTS (
        SELECT 1
        FROM application_user
        WHERE email = p_email
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email already registered';
    ELSE
        INSERT INTO application_user (user_name, email, password, role)
        VALUES (p_user_name, p_email, p_password, 'Team Owner');

        SELECT 'Registration successful' AS message, LAST_INSERT_ID() AS user_id;
    END IF;
END $$

DELIMITER ;

-- ============================================================
-- 14. LOGIN PROCEDURE
-- ============================================================

DROP PROCEDURE IF EXISTS login_user;

DELIMITER $$

CREATE PROCEDURE login_user(
    IN p_email VARCHAR(255),
    IN p_password VARCHAR(255)
)
BEGIN
    IF EXISTS (
        SELECT 1
        FROM application_user
        WHERE email = p_email AND password = p_password
    ) THEN
        SELECT user_id, user_name, email, role
        FROM application_user
        WHERE email = p_email AND password = p_password;
    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid email or password';
    END IF;
END $$

DELIMITER ;

-- ============================================================
-- 15. JOIN: TEAM AND OWNER DETAILS
-- ============================================================

SELECT
    t.team_id,
    t.team_name,
    u.user_id,
    u.user_name AS team_owner,
    u.email AS owner_email
FROM team t
INNER JOIN application_user u
    ON t.owner_user_id = u.user_id;

-- ============================================================
-- 16. JOIN: CLOUD RESOURCE AND ACCOUNT DETAILS
-- ============================================================

SELECT
    cr.resource_id,
    cr.resource_name,
    cr.resource_uid,
    cr.resource_type,
    cr.region,
    cr.status,
    ca.provider,
    ca.account_name
FROM cloud_resource cr
INNER JOIN cloud_account ca
    ON cr.account_id = ca.account_id;

-- ============================================================
-- 17. JOIN: RESOURCE AND TAG DETAILS
-- ============================================================

SELECT
    cr.resource_name,
    tk.key_name AS tag_category,
    tv.value_name AS tag_value
FROM cloud_resource cr
INNER JOIN resource_tag rt
    ON cr.resource_id = rt.resource_id
INNER JOIN tag_value tv
    ON rt.tag_value_id = tv.tag_value_id
INNER JOIN tag_key tk
    ON tv.tag_key_id = tk.tag_key_id
ORDER BY cr.resource_id;

-- ============================================================
-- 18. JOIN: DAILY RESOURCE COST DETAILS
-- ============================================================

SELECT
    drc.cost_id,
    drc.cost_date,
    cr.resource_name,
    cr.resource_type,
    drc.daily_cost,
    drc.avg_utilization
FROM daily_resource_cost drc
INNER JOIN cloud_resource cr
    ON drc.resource_id = cr.resource_id
ORDER BY drc.cost_date, cr.resource_name;

-- ============================================================
-- 19. JOIN: TEAM BUDGET AND ACTUAL SPENDING
-- ============================================================

SELECT
    t.team_id,
    t.team_name,
    tb.budget_amount,
    COALESCE(SUM(drc.daily_cost), 0) AS total_spending,
    tb.budget_amount - COALESCE(SUM(drc.daily_cost), 0) AS remaining_budget
FROM team t
INNER JOIN team_budget tb
    ON t.team_id = tb.team_id
LEFT JOIN team_tag_mapping ttm
    ON t.team_id = ttm.team_id
LEFT JOIN tag_value tv
    ON ttm.tag_value_id = tv.tag_value_id
LEFT JOIN resource_tag rt
    ON tv.tag_value_id = rt.tag_value_id
LEFT JOIN daily_resource_cost drc
    ON rt.resource_id = drc.resource_id
    AND drc.cost_date BETWEEN tb.start_date AND tb.end_date
GROUP BY
    t.team_id,
    t.team_name,
    tb.budget_id,
    tb.budget_amount;

-- ============================================================
-- 20. JOIN: BUDGET ALERT DETAILS
-- ============================================================

SELECT
    ba.alert_id,
    t.team_name,
    tb.budget_amount,
    ba.threshold_percentage,
    ba.actual_spend,
    ba.alert_message,
    ba.alert_status,
    ba.created_at
FROM budget_alert ba
INNER JOIN team_budget tb
    ON ba.budget_id = tb.budget_id
INNER JOIN team t
    ON tb.team_id = t.team_id
ORDER BY ba.created_at DESC;

-- ============================================================
-- 21. JOIN: RECOMMENDATION AND RESOURCE DETAILS
-- ============================================================

SELECT
    r.recommendation_id,
    cr.resource_name,
    cr.resource_type,
    r.recommendation_type,
    r.description,
    r.estimated_monthly_savings,
    r.status,
    r.created_at,
    r.resolved_at
FROM recommendation r
INNER JOIN cloud_resource cr
    ON r.resource_id = cr.resource_id
ORDER BY r.created_at DESC;

-- ============================================================
-- 22. JOIN: TEAM-WISE CLOUD COST SUMMARY
-- ============================================================

SELECT
    t.team_name,
    SUM(drc.daily_cost) AS total_cloud_cost,
    AVG(drc.avg_utilization) AS average_utilization,
    COUNT(DISTINCT cr.resource_id) AS total_resources
FROM team t
INNER JOIN team_tag_mapping ttm
    ON t.team_id = ttm.team_id
INNER JOIN tag_value tv
    ON ttm.tag_value_id = tv.tag_value_id
INNER JOIN resource_tag rt
    ON tv.tag_value_id = rt.tag_value_id
INNER JOIN cloud_resource cr
    ON rt.resource_id = cr.resource_id
INNER JOIN daily_resource_cost drc
    ON cr.resource_id = drc.resource_id
GROUP BY
    t.team_id,
    t.team_name;

-- ============================================================
-- 23. JOIN: FINOPS DASHBOARD SUMMARY
-- ============================================================

SELECT
    t.team_name,
    u.user_name AS team_owner,
    ca.provider,
    cr.resource_name,
    cr.resource_type,
    drc.cost_date,
    drc.daily_cost,
    drc.avg_utilization,
    tb.budget_amount
FROM team t
INNER JOIN application_user u
    ON t.owner_user_id = u.user_id
INNER JOIN team_tag_mapping ttm
    ON t.team_id = ttm.team_id
INNER JOIN tag_value tv
    ON ttm.tag_value_id = tv.tag_value_id
INNER JOIN resource_tag rt
    ON tv.tag_value_id = rt.tag_value_id
INNER JOIN cloud_resource cr
    ON rt.resource_id = cr.resource_id
INNER JOIN cloud_account ca
    ON cr.account_id = ca.account_id
INNER JOIN daily_resource_cost drc
    ON cr.resource_id = drc.resource_id
INNER JOIN team_budget tb
    ON t.team_id = tb.team_id
    AND drc.cost_date BETWEEN tb.start_date AND tb.end_date
ORDER BY
    t.team_name,
    drc.cost_date;

-- ============================================================
-- 24. PROCEDURE TESTING
-- ============================================================

-- CALL signup_user('Karthik', 'karthik@company.com', 'sample_password');

CALL login_user('ashwin@company.com', 'sample_hash_1');

-- ============================================================
-- 25. VERIFICATION
-- ============================================================

SELECT * FROM application_user;
SELECT * FROM cloud_account;
SELECT * FROM team;
SELECT * FROM cloud_resource;
SELECT * FROM tag_key;
SELECT * FROM tag_value;
SELECT * FROM resource_tag;
SELECT * FROM team_tag_mapping;
SELECT * FROM daily_resource_cost;
SELECT * FROM team_budget;
SELECT * FROM budget_alert;
SELECT * FROM recommendation;

SHOW PROCEDURE STATUS
WHERE Db = 'FinOps_Cloud_Cost_Optimization_Model';