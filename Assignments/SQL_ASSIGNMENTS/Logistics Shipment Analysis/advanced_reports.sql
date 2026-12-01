-- =====================================================
-- SET 1: LOGISTICS SHIPMENT ANALYSIS
-- MySQL Version: 8.4 LTS
-- =====================================================

-- 1. CREATE DATABASE

CREATE DATABASE IF NOT EXISTS logistics_analysis;
USE logistics_analysis;


-- =====================================================
-- 2. CREATE TABLES
-- =====================================================

CREATE TABLE hubs (
    hub_id INT PRIMARY KEY,
    hub_name VARCHAR(100) NOT NULL,
    city VARCHAR(100) NOT NULL
);

CREATE TABLE carriers (
    carrier_id INT PRIMARY KEY,
    carrier_name VARCHAR(100) NOT NULL
);

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    city VARCHAR(100)
);

CREATE TABLE employees (
    employee_id INT PRIMARY KEY,
    employee_name VARCHAR(100) NOT NULL,
    supervisor_id INT NULL,
    FOREIGN KEY (supervisor_id) REFERENCES employees(employee_id)
);

CREATE TABLE shipments (
    shipment_id INT PRIMARY KEY,
    customer_id INT NOT NULL,
    carrier_id INT NOT NULL,
    origin_hub_id INT NOT NULL,
    destination_hub_id INT NOT NULL,
    employee_id INT NOT NULL,
    ship_date DATE NOT NULL,
    promised_delivery_date DATE NOT NULL,
    actual_delivery_date DATE NOT NULL,
    shipping_cost DECIMAL(10,2) NOT NULL,

    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (carrier_id) REFERENCES carriers(carrier_id),
    FOREIGN KEY (origin_hub_id) REFERENCES hubs(hub_id),
    FOREIGN KEY (destination_hub_id) REFERENCES hubs(hub_id),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
);

CREATE TABLE delivery_events (
    event_id INT PRIMARY KEY,
    shipment_id INT NOT NULL,
    event_description VARCHAR(150) NOT NULL,
    event_date DATE NOT NULL,
    FOREIGN KEY (shipment_id) REFERENCES shipments(shipment_id)
);


-- =====================================================
-- 3. INSERT SAMPLE DATA
-- =====================================================

-- HUBS

INSERT INTO hubs VALUES
(1, 'Chennai Hub', 'Chennai'),
(2, 'Bangalore Hub', 'Bangalore'),
(3, 'Hyderabad Hub', 'Hyderabad'),
(4, 'Mumbai Hub', 'Mumbai');


-- CARRIERS

INSERT INTO carriers VALUES
(1, 'FastTrack Logistics'),
(2, 'SafeShip Express'),
(3, 'BlueDart Cargo');


-- CUSTOMERS

INSERT INTO customers VALUES
(1, 'Ashwin', 'Chennai'),
(2, 'Rahul', 'Bangalore'),
(3, 'Priya', 'Hyderabad'),
(4, 'Sneha', 'Mumbai');


-- EMPLOYEES
-- Employee 1 is the top-level manager.

INSERT INTO employees VALUES
(1, 'Ramesh', NULL),
(2, 'Vijay', 1),
(3, 'Meena', 1),
(4, 'Karthik', 2);


-- SHIPMENTS

INSERT INTO shipments VALUES
(101, 1, 1, 1, 2, 2, '2026-11-01', '2026-11-03', '2026-11-06', 500),
(102, 1, 2, 1, 3, 3, '2026-11-02', '2026-11-05', '2026-11-05', 700),
(103, 1, 1, 2, 1, 2, '2026-11-04', '2026-11-06', '2026-11-10', 400),
(104, 1, 3, 3, 4, 4, '2026-11-05', '2026-11-08', '2026-11-11', 900),
(105, 2, 1, 1, 4, 2, '2026-11-06', '2026-11-09', '2026-11-09', 600),
(106, 2, 2, 2, 3, 3, '2026-11-07', '2026-11-10', '2026-11-14', 800),
(107, 2, 2, 3, 1, 3, '2026-11-08', '2026-11-11', '2026-11-12', 300),
(108, 3, 3, 3, 2, 4, '2026-11-09', '2026-11-12', '2026-11-16', 1000),
(109, 3, 1, 2, 4, 2, '2026-11-10', '2026-11-13', '2026-11-15', 550),
(110, 4, 3, 1, 2, 4, '2026-11-11', '2026-11-14', '2026-11-20', 1200),
(111, 4, 2, 3, 3, 3, '2026-11-12', '2026-11-15', '2026-11-15', 650),
(112, 4, 1, 3, 4, 2, '2026-11-13', '2026-11-16', '2026-11-19', 750);


-- DELIVERY EVENTS
-- Shipments 107, 109 and 111 intentionally have no events.

INSERT INTO delivery_events VALUES
(1, 101, 'Shipment picked up', '2026-11-01'),
(2, 101, 'Shipment delivered', '2026-11-06'),
(3, 102, 'Shipment delivered', '2026-11-05'),
(4, 103, 'Shipment delivered', '2026-11-10'),
(5, 104, 'Shipment delivered', '2026-11-11'),
(6, 105, 'Shipment delivered', '2026-11-09'),
(7, 106, 'Shipment delivered', '2026-11-14'),
(8, 108, 'Shipment delivered', '2026-11-16'),
(9, 110, 'Shipment delivered', '2026-11-20'),
(10, 112, 'Shipment delivered', '2026-11-19');


-- =====================================================
-- 4. TEN BUSINESS QUERIES
-- =====================================================


-- QUERY 1:
-- SHIPMENTS DELAYED BY MORE THAN TWO DAYS
-- INNER JOIN: shipment, carrier and customer details.

SELECT
    s.shipment_id,
    cu.customer_name,
    ca.carrier_name,
    s.ship_date,
    s.promised_delivery_date,
    s.actual_delivery_date,
    DATEDIFF(
        s.actual_delivery_date,
        s.promised_delivery_date
    ) AS delay_days
FROM shipments s
INNER JOIN customers cu
    ON s.customer_id = cu.customer_id
INNER JOIN carriers ca
    ON s.carrier_id = ca.carrier_id
WHERE DATEDIFF(
    s.actual_delivery_date,
    s.promised_delivery_date
) > 2
ORDER BY delay_days DESC;


-- QUERY 2:
-- HUBS WITH NO OUTBOUND SHIPMENTS
-- LEFT JOIN keeps all hubs.

SELECT
    h.hub_id,
    h.hub_name,
    h.city
FROM hubs h
LEFT JOIN shipments s
    ON h.hub_id = s.origin_hub_id
WHERE s.shipment_id IS NULL;


-- QUERY 3:
-- EMPLOYEES WITH THEIR SUPERVISORS
-- SELF JOIN: employees table joins itself.

SELECT
    e.employee_id,
    e.employee_name,
    sp.employee_name AS supervisor_name
FROM employees e
LEFT JOIN employees sp
    ON e.supervisor_id = sp.employee_id
ORDER BY e.employee_id;


-- QUERY 4:
-- OUTBOUND SHIPMENT COUNT FOR EVERY HUB
-- RIGHT JOIN keeps every hub, including hubs with zero shipments.

SELECT
    h.hub_id,
    h.hub_name,
    COUNT(s.shipment_id) AS outbound_shipment_count
FROM shipments s
RIGHT JOIN hubs h
    ON s.origin_hub_id = h.hub_id
GROUP BY h.hub_id, h.hub_name
ORDER BY h.hub_id;


-- QUERY 5:
-- CUSTOMERS WHO HAVE SHIPPED TO EVERY HUB
-- Uses double NOT EXISTS.

SELECT
    c.customer_id,
    c.customer_name
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM hubs h
    WHERE NOT EXISTS (
        SELECT 1
        FROM shipments s
        WHERE s.customer_id = c.customer_id
          AND s.destination_hub_id = h.hub_id
    )
);


-- QUERY 6:
-- CARRIERS WHOSE AVERAGE DELAY IS ABOVE THE OVERALL AVERAGE
-- Uses ALL with a scalar aggregate subquery.

SELECT
    ca.carrier_id,
    ca.carrier_name,
    ROUND(
        AVG(DATEDIFF(
            s.actual_delivery_date,
            s.promised_delivery_date
        )),
        2
    ) AS average_delay_days
FROM carriers ca
INNER JOIN shipments s
    ON ca.carrier_id = s.carrier_id
GROUP BY ca.carrier_id, ca.carrier_name
HAVING AVG(DATEDIFF(
    s.actual_delivery_date,
    s.promised_delivery_date
)) > ALL (
    SELECT AVG(DATEDIFF(
        actual_delivery_date,
        promised_delivery_date
    ))
    FROM shipments
);


-- QUERY 7:
-- SHIPMENTS WITH COST GREATER THAN ANY SHIPMENT
-- FROM CHENNAI HUB
-- Uses ANY and IN.

SELECT
    s.shipment_id,
    h.hub_name AS origin_hub,
    s.shipping_cost
FROM shipments s
INNER JOIN hubs h
    ON s.origin_hub_id = h.hub_id
WHERE s.origin_hub_id IN (
    SELECT hub_id
    FROM hubs
    WHERE city IN ('Chennai', 'Bangalore')
)
AND s.shipping_cost > ANY (
    SELECT shipping_cost
    FROM shipments
    WHERE origin_hub_id = 1
)
ORDER BY s.shipping_cost DESC;


-- QUERY 8:
-- SHIPMENTS WITHOUT DELIVERY EVENTS
-- Uses EXISTS to check for matching events.

SELECT
    s.shipment_id,
    cu.customer_name,
    s.ship_date,
    s.actual_delivery_date
FROM shipments s
INNER JOIN customers cu
    ON s.customer_id = cu.customer_id
WHERE NOT EXISTS (
    SELECT 1
    FROM delivery_events de
    WHERE de.shipment_id = s.shipment_id
)
ORDER BY s.shipment_id;


-- QUERY 9:
-- CUSTOMERS WHOSE SHIPMENT COUNT IS ABOVE THE AVERAGE
-- Uses IN and nested aggregate subqueries.

SELECT
    c.customer_id,
    c.customer_name,
    COUNT(s.shipment_id) AS shipment_count
FROM customers c
INNER JOIN shipments s
    ON c.customer_id = s.customer_id
WHERE c.customer_id IN (
    SELECT customer_id
    FROM shipments
    GROUP BY customer_id
    HAVING COUNT(*) > (
        SELECT AVG(customer_shipment_count)
        FROM (
            SELECT COUNT(*) AS customer_shipment_count
            FROM shipments
            GROUP BY customer_id
        ) AS shipment_averages
    )
)
GROUP BY c.customer_id, c.customer_name;


-- QUERY 10:
-- SECOND-HIGHEST SHIPPING COST PER HUB
-- Uses a nested correlated subquery.
-- Finds the second-highest DISTINCT shipping cost.

SELECT
    h.hub_id,
    h.hub_name,
    (
        SELECT MAX(s1.shipping_cost)
        FROM shipments s1
        WHERE s1.origin_hub_id = h.hub_id
          AND s1.shipping_cost < (
              SELECT MAX(s2.shipping_cost)
              FROM shipments s2
              WHERE s2.origin_hub_id = h.hub_id
          )
    ) AS second_highest_shipping_cost
FROM hubs h
ORDER BY h.hub_id;


-- =====================================================
-- 5. TWO SUBQUERY-TO-JOIN REWRITES
-- =====================================================


-- REWRITE 1:
-- CUSTOMERS WHO SHIPPED TO EVERY HUB
-- JOIN + GROUP BY alternative to QUERY 5.

SELECT
    c.customer_id,
    c.customer_name
FROM customers c
INNER JOIN shipments s
    ON c.customer_id = s.customer_id
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(DISTINCT s.destination_hub_id) = (
    SELECT COUNT(*)
    FROM hubs
);


-- REWRITE 2:
-- CUSTOMERS WHOSE SHIPMENT COUNT IS ABOVE THE AVERAGE
-- JOIN alternative to QUERY 9.

SELECT
    customer_counts.customer_id,
    c.customer_name,
    customer_counts.shipment_count
FROM (
    SELECT
        customer_id,
        COUNT(*) AS shipment_count
    FROM shipments
    GROUP BY customer_id
) AS customer_counts
INNER JOIN customers c
    ON customer_counts.customer_id = c.customer_id
CROSS JOIN (
    SELECT AVG(shipment_count) AS average_shipments
    FROM (
        SELECT COUNT(*) AS shipment_count
        FROM shipments
        GROUP BY customer_id
    ) AS counts_by_customer
) AS overall_average
WHERE customer_counts.shipment_count > overall_average.average_shipments;