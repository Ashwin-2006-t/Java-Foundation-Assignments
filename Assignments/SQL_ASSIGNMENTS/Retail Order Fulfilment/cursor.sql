-- =========================================================
-- FILE: cursor.sql
-- SET 1: RETAIL ORDER FULFILMENT
-- Run views.sql first.
-- =========================================================

USE retail_order_fulfilment;

DELIMITER $$


-- =========================================================
-- 1. CURSOR-BASED PROCEDURE
--
-- Finds pending orders older than three days.
-- Processes one order at a time.
-- Inserts a follow-up record for each matching order.
--
-- NOT FOUND handler stops the loop when the cursor
-- has no more rows.
-- =========================================================

DROP PROCEDURE IF EXISTS sp_create_pending_order_followups_cursor$$

CREATE PROCEDURE sp_create_pending_order_followups_cursor()
BEGIN
    DECLARE v_order_id INT;
    DECLARE v_done INT DEFAULT 0;

    -- Cursor selects old pending orders without follow-ups.
    DECLARE order_cursor CURSOR FOR
        SELECT o.order_id
        FROM orders o
        WHERE o.order_status = 'PENDING'
          AND o.order_date < DATE_SUB(NOW(), INTERVAL 3 DAY)
          AND NOT EXISTS (
              SELECT 1
              FROM order_followups f
              WHERE f.order_id = o.order_id
          )
        ORDER BY o.order_id;

    -- Handler sets v_done when FETCH finds no more rows.
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    OPEN order_cursor;

    read_loop: LOOP

        FETCH order_cursor INTO v_order_id;

        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        INSERT INTO order_followups (
            order_id,
            followup_date,
            followup_note
        )
        VALUES (
            v_order_id,
            NOW(),
            'Order pending for more than three days. Follow-up required.'
        );

    END LOOP;

    CLOSE order_cursor;
END$$


-- =========================================================
-- 2. TEST CURSOR-BASED APPROACH
-- =========================================================

CALL sp_create_pending_order_followups_cursor();

SELECT *
FROM order_followups
ORDER BY followup_id;


-- =========================================================
-- 3. SET-BASED APPROACH
--
-- Does the same task using one INSERT ... SELECT.
-- No cursor or row-by-row loop is required.
-- =========================================================

-- Clear test output so that the set-based result can
-- be demonstrated independently.
DELETE FROM order_followups;

INSERT INTO order_followups (
    order_id,
    followup_date,
    followup_note
)
SELECT
    o.order_id,
    NOW(),
    'Order pending for more than three days. Follow-up required.'
FROM orders o
WHERE o.order_status = 'PENDING'
  AND o.order_date < DATE_SUB(NOW(), INTERVAL 3 DAY)
  AND NOT EXISTS (
      SELECT 1
      FROM order_followups f
      WHERE f.order_id = o.order_id
  );


-- Display set-based results.

SELECT *
FROM order_followups
ORDER BY followup_id;


-- =========================================================
-- 4. VERIFY THAT BOTH METHODS PRODUCE THE SAME RESULT
-- =========================================================

SELECT
    o.order_id,
    o.order_status,
    o.order_date,
    f.followup_id,
    f.followup_date,
    f.followup_note
FROM orders o
LEFT JOIN order_followups f
    ON o.order_id = f.order_id
WHERE o.order_status = 'PENDING'
  AND o.order_date < DATE_SUB(NOW(), INTERVAL 3 DAY)
ORDER BY o.order_id;

DELIMITER ;