-- DROP DATABASE IF EXISTS hotel_system;
CREATE DATABASE hotel_system;
USE hotel_system;

------------------------------------------------------
-- USERS TABLE
------------------------------------------------------
CREATE TABLE users (
    user_id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100),
    phone_number VARCHAR(20),
    mail_id VARCHAR(100),
    billing_address VARCHAR(255)
);

INSERT INTO users VALUES
('USR001', 'John Doe', '9876543210', 'john@example.com', 'Delhi'),
('USR002', 'Alice Smith', '9876567890', 'alice@example.com', 'Mumbai'),
('USR003', 'Bob Johnson', '9876001122', 'bob@example.com', 'Chennai'),
('USR004', 'David White', '9876112233', 'david@example.com', 'Pune'),
('USR005', 'Johnson', '9876001155', 'johnson@example.com', 'hyd'),
('USR006', 'White', '9876112223', 'white@example.com', 'benguluru');


------------------------------------------------------
-- ITEMS TABLE
------------------------------------------------------
CREATE TABLE items (
    item_id VARCHAR(50) PRIMARY KEY,
    item_name VARCHAR(100),
    item_rate DECIMAL(10,2)
);

INSERT INTO items VALUES
('ITM01', 'Tawa Paratha', 18),
('ITM02', 'Mix Veg', 89),
('ITM03', 'Paneer Butter Masala', 150),
('ITM04', 'Tea', 10),
('ITM05', 'Coffee', 20);


------------------------------------------------------
-- BOOKINGS TABLE
------------------------------------------------------
CREATE TABLE bookings (
    booking_id VARCHAR(50) PRIMARY KEY,
    booking_date DATETIME,
    room_no VARCHAR(20),
    user_id VARCHAR(50),
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

INSERT INTO bookings VALUES
('BK001', '2021-09-23 07:36:48', 'RM101', 'USR001'),
('BK002', '2021-11-05 09:00:00', 'RM102', 'USR002'),
('BK003', '2021-11-15 18:30:00', 'RM103', 'USR003'),
('BK004', '2021-10-10 14:00:00', 'RM104', 'USR004');

------------------------------------------------------
-- BOOKING COMMERCIALS TABLE
------------------------------------------------------
CREATE TABLE booking_commercials (
    id VARCHAR(50) PRIMARY KEY,
    booking_id VARCHAR(50),
    bill_id VARCHAR(50),
    bill_date DATETIME,
    item_id VARCHAR(50),
    item_quantity DECIMAL(10,2),
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id),
    FOREIGN KEY (item_id) REFERENCES items(item_id)
);

INSERT INTO booking_commercials VALUES
('BC001', 'BK001', 'BILL001', '2021-09-23 12:03:22', 'ITM01', 3),
('BC002', 'BK001', 'BILL001', '2021-09-23 12:03:22', 'ITM02', 1),
('BC003', 'BK002', 'BILL002', '2021-11-05 12:30:00', 'ITM03', 2),
('BC004', 'BK002', 'BILL002', '2021-11-05 12:30:00', 'ITM04', 4),
('BC005', 'BK003', 'BILL003', '2021-11-15 20:00:00', 'ITM05', 2),
('BC006', 'BK004', 'BILL004', '2021-10-10 16:15:00', 'ITM01', 10),
('BC007', 'BK004', 'BILL004', '2021-10-10 16:15:00', 'ITM04', 6);

--------------------------------------------------------
-- 1) For every user — user_id and their last booked room_no

-- Includes users with no bookings (NULL room_no).
-------------------------------------------------------------

WITH last_booking AS (
  SELECT
    user_id,
    room_no,
    ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY booking_date DESC) AS rn
  FROM bookings
)
SELECT
  u.user_id,
  lb.room_no AS last_room_no
FROM users u
LEFT JOIN last_booking lb
  ON u.user_id = lb.user_id AND lb.rn = 1
ORDER BY u.user_id;

---------------------------------------------------------
-- 2) booking_id and total billing amount for every booking created in November 2021

-- (Total = sum of item_rate * item_quantity for that booking.)

SELECT
  b.booking_id,
  COALESCE(SUM(i.item_rate * bc.item_quantity), 0) AS total_amount
FROM bookings b
LEFT JOIN booking_commercials bc ON bc.booking_id = b.booking_id
LEFT JOIN items i ON i.item_id = bc.item_id
WHERE b.booking_date >= '2021-11-01' AND b.booking_date < '2021-12-01'
GROUP BY b.booking_id
ORDER BY b.booking_id;


------------------------------------------
-- 3) bill_id and bill amount of bills raised in October 2021 with bill amount > 1000

-- (Using booking_commercials.bill_date.)

SELECT
  bc.bill_id,
  SUM(i.item_rate * bc.item_quantity) AS bill_amount
FROM booking_commercials bc
JOIN items i ON i.item_id = bc.item_id
WHERE bc.bill_date >= '2021-10-01' AND bc.bill_date < '2021-11-01'
GROUP BY bc.bill_id
HAVING SUM(i.item_rate * bc.item_quantity) > 1000
ORDER BY bill_amount DESC;


--------------------------------------
-- 4) Most ordered and least ordered item of each month in 2021


WITH monthly AS (
    SELECT 
        MONTH(bc.bill_date) AS month,
        bc.item_id,
        SUM(bc.item_quantity) AS qty
    FROM booking_commercials bc
    WHERE YEAR(bc.bill_date) = 2021
    GROUP BY MONTH(bc.bill_date), bc.item_id
),
ranked AS (
    SELECT *,
        RANK() OVER (PARTITION BY month ORDER BY qty DESC) AS rk_most,
        RANK() OVER (PARTITION BY month ORDER BY qty ASC) AS rk_least
    FROM monthly
)
SELECT 
    month,
    item_id,
    qty,
    CASE WHEN rk_most = 1 THEN 'Most Ordered' END AS most_ordered,
    CASE WHEN rk_least = 1 THEN 'Least Ordered' END AS least_ordered
FROM ranked
WHERE rk_most = 1 OR rk_least = 1;

---------------------------------------------
-- 5) Customers with the second-highest bill value of each month in 2021

WITH bill_summary AS (
    SELECT 
        MONTH(bc.bill_date) AS month,
        bc.bill_id,
        SUM(bc.item_quantity * i.item_rate) AS bill_amount
    FROM booking_commercials bc
    JOIN items i ON bc.item_id = i.item_id
    WHERE YEAR(bc.bill_date) = 2021
    GROUP BY bc.bill_id, MONTH(bc.bill_date)
),
ranked AS (
    SELECT *,
        DENSE_RANK() OVER (PARTITION BY month ORDER BY bill_amount DESC) AS rk
    FROM bill_summary
)
SELECT 
    month,
    bill_id,
    bill_amount
FROM ranked
WHERE rk = 2;




