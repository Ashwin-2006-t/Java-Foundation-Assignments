
-- ============================================
-- cursor.sql
-- Set 2: Insurance Premium Processing
-- ============================================

USE insurance_premium_processing;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_lapse_policies_cursor$$

CREATE PROCEDURE sp_lapse_policies_cursor(
    INOUT p_processed_count INT
)
BEGIN
    DECLARE v_policy_id INT;
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_count INT DEFAULT 0;

    -- Cursor selects policies whose premium is overdue and unpaid.
    DECLARE policy_cursor CURSOR FOR
        SELECT policy_id
        FROM policies
        WHERE policy_status = 'ACTIVE'
          AND premium_paid = FALSE
          AND premium_due_date < CURDATE();

    -- Handler runs when cursor has no more rows.
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    OPEN policy_cursor;

    policy_loop: LOOP

        FETCH policy_cursor INTO v_policy_id;

        IF v_done = 1 THEN
            LEAVE policy_loop;
        END IF;

        -- Change policy status to LAPSED.
        UPDATE policies
        SET policy_status = 'LAPSED'
        WHERE policy_id = v_policy_id
          AND policy_status = 'ACTIVE';

        IF ROW_COUNT() > 0 THEN

            -- Record the status change.
            INSERT INTO lapse_log
            (
                policy_id,
                previous_status,
                new_status,
                log_message
            )
            VALUES
            (
                v_policy_id,
                'ACTIVE',
                'LAPSED',
                'Premium payment overdue and unpaid'
            );

            SET v_count = v_count + 1;

        END IF;

    END LOOP;

    CLOSE policy_cursor;

    -- Add newly processed count to the caller's count.
    SET p_processed_count = p_processed_count + v_count;

    COMMIT;
END$$

DELIMITER ;

-- ============================================
-- 1. Test cursor procedure with INOUT parameter
-- ============================================

SET @processed = 0;

CALL sp_lapse_policies_cursor(@processed);

SELECT @processed AS total_policies_processed;

-- View updated policies
SELECT
    policy_id,
    policy_number,
    premium_due_date,
    premium_paid,
    policy_status
FROM policies
ORDER BY policy_id;

-- View lapse log
SELECT *
FROM lapse_log
ORDER BY log_id;


-- ============================================
-- 2. Set-based alternative
--    Insert logs for all eligible policies.
--    Then update all eligible policies together.
-- ============================================

START TRANSACTION;

INSERT INTO lapse_log
(
    policy_id,
    previous_status,
    new_status,
    log_message
)
SELECT
    policy_id,
    'ACTIVE',
    'LAPSED',
    'Premium payment overdue and unpaid'
FROM policies
WHERE policy_status = 'ACTIVE'
  AND premium_paid = FALSE
  AND premium_due_date < CURDATE();

UPDATE policies
SET policy_status = 'LAPSED'
WHERE policy_status = 'ACTIVE'
  AND premium_paid = FALSE
  AND premium_due_date < CURDATE();

COMMIT;

-- Verify set-based result
SELECT
    p.policy_id,
    p.policy_number,
    p.policy_status,
    l.logged_at,
    l.log_message
FROM policies p
JOIN lapse_log l
    ON p.policy_id = l.policy_id
ORDER BY p.policy_id;
