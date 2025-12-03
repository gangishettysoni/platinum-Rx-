-- SELECT * FROM clinic_system.clinics;

-- DROP DATABASE IF EXISTS clinic_system;
CREATE DATABASE clinic_system;
USE clinic_system;

------------------------------------------------------
-- CLINICS TABLE
------------------------------------------------------
CREATE TABLE clinics (
    cid VARCHAR(50) PRIMARY KEY,
    clinic_name VARCHAR(100),
    city VARCHAR(50),
    state VARCHAR(50),
    country VARCHAR(50)
);
-- select * from clinics
INSERT INTO clinics VALUES
('C001', 'XYZ Clinic', 'Delhi', 'Delhi', 'India'),
('C002', 'Care Plus Clinic', 'Mumbai', 'Maharashtra', 'India'),
('C003', 'HealthFirst', 'Chennai', 'Tamil Nadu', 'India');

------------------------------------------------------
-- CUSTOMER TABLE
------------------------------------------------------
CREATE TABLE customer (
    uid VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100),
    mobile VARCHAR(20)
);

INSERT INTO customer VALUES
('U001', 'John Doe', '9999999991'),
('U002', 'Alice', '9999999992'),
('U003', 'Michael', '9999999993');

------------------------------------------------------
-- CLINIC SALES TABLE
------------------------------------------------------
CREATE TABLE clinic_sales (
    oid VARCHAR(50) PRIMARY KEY,
    uid VARCHAR(50),
    cid VARCHAR(50),
    amount DECIMAL(10,2),
    datetime DATETIME,
    sales_channel VARCHAR(50),
    FOREIGN KEY (uid) REFERENCES customer(uid),
    FOREIGN KEY (cid) REFERENCES clinics(cid)
);

INSERT INTO clinic_sales VALUES

('ORD001', 'U001', 'C001', 24999, '2021-09-23 12:03:22', 'sodat'),
('ORD002', 'U002', 'C002', 15000, '2021-09-23 10:15:00', 'walkin'),
('ORD003', 'U003', 'C003', 12000, '2021-09-10 09:00:00', 'app'),
('ORD004', 'U001', 'C002', 18000, '2021-09-20 16:00:00', 'walkin'),
('ORD005', 'U002', 'C001', 21000, '2021-09-12 14:30:00', 'sodat');


------------------------------------------------------
-- EXPENSES TABLE
------------------------------------------------------
CREATE TABLE expenses (
    eid VARCHAR(50) PRIMARY KEY,
    cid VARCHAR(50),
    description VARCHAR(255),
    amount DECIMAL(10,2),
    datetime DATETIME,
    FOREIGN KEY (cid) REFERENCES clinics(cid)
);

INSERT INTO expenses VALUES
('EXP001', 'C001', 'First aid supplies', 557, '2021-09-23 07:36:48'),
('EXP002', 'C002', 'Utilities', 1200, '2021-09-20 08:00:00'),
('EXP003', 'C003', 'Staff Lunch', 900, '2021-09-15 12:00:00'),
('EXP004', 'C001', 'Stationery', 300, '2021-09-10 09:00:00'),
('EXP005', 'C002', 'Maintenance', 2000, '2021-09-12 11:00:00');

------------------------------------------


SELECT 
    sales_channel,
    SUM(amount) AS revenue
FROM clinic_sales
WHERE YEAR(datetime) = 2021
GROUP BY sales_channel;

------------------------------------

SELECT 
    uid,
    SUM(amount) AS total_revenue
FROM clinic_sales
WHERE YEAR(datetime) = 2021
GROUP BY uid
ORDER BY total_revenue DESC
LIMIT 10;

------------------------------------

WITH revenue AS (
    SELECT 
        MONTH(datetime) AS month,
        SUM(amount) AS total_revenue
    FROM clinic_sales
    WHERE YEAR(datetime) = 2021
    GROUP BY MONTH(datetime)
),
expense AS (
    SELECT 
        MONTH(datetime) AS month,
        SUM(amount) AS total_expense
    FROM expenses
    WHERE YEAR(datetime) = 2021
    GROUP BY MONTH(datetime)
)
SELECT 
    r.month,
    r.total_revenue,
    e.total_expense,
    (r.total_revenue - e.total_expense) AS profit,
    CASE 
        WHEN (r.total_revenue - e.total_expense) > 0 THEN 'Profitable'
        ELSE 'Not Profitable'
    END AS status
FROM revenue r
LEFT JOIN expense e USING(month)
ORDER BY r.month;

-----------------------------

WITH profit_calc AS (
    SELECT 
        cs.cid,
        c.city,
        SUM(cs.amount) AS revenue,
        (SELECT SUM(e.amount)
         FROM expenses e
         WHERE e.cid = cs.cid AND MONTH(e.datetime) = 9) AS expense
    FROM clinic_sales cs
    JOIN clinics c ON cs.cid = c.cid
    WHERE MONTH(cs.datetime) = 9
    GROUP BY cs.cid, c.city
),
ranked AS (
    SELECT *,
        (revenue - expense) AS profit,
        RANK() OVER (PARTITION BY city ORDER BY (revenue - expense) DESC) AS rk
    FROM profit_calc
)
SELECT city, cid, profit
FROM ranked
WHERE rk = 1;

--------------------------------

WITH profit_calc AS (
    SELECT 
        cs.cid,
        c.state,
        SUM(cs.amount) AS revenue,
        (SELECT SUM(e.amount)
         FROM expenses e
         WHERE e.cid = cs.cid AND MONTH(e.datetime) = 9) AS expense
    FROM clinic_sales cs
    JOIN clinics c ON cs.cid = c.cid
    WHERE MONTH(cs.datetime) = 9
    GROUP BY cs.cid, c.state
),
ranked AS (
    SELECT *,
        (revenue - expense) AS profit,
        DENSE_RANK() OVER (PARTITION BY state ORDER BY (revenue - expense) ASC) AS rk
    FROM profit_calc
)
SELECT state, cid, profit
FROM ranked
WHERE rk = 1;


