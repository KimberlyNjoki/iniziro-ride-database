-- ============================================================
-- INIZIRO RIDE DATABASE PROJECT
-- MySQL 8.0.16+ compatible
-- Database: iniziro_ride_db
--
-- This script creates the database structure, constraints,
-- two stored procedures, two triggers, and example queries.
-- It does not contain the 250 synthetic CSV data rows.
-- Export table data separately from MySQL Workbench before
-- treating this as a full database backup.
-- ============================================================

CREATE DATABASE IF NOT EXISTS iniziro_ride_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE iniziro_ride_db;

-- ------------------------------------------------------------
-- 1. TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS passengers (
    passenger_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(30) NOT NULL,
    registration_date DATE
);

CREATE TABLE IF NOT EXISTS drivers (
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(30) NOT NULL,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    driver_status ENUM('available', 'busy', 'inactive')
        DEFAULT 'available',
    registration_date DATE
);

CREATE TABLE IF NOT EXISTS vehicles (
    vehicle_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_id INT NOT NULL,
    vehicle_model VARCHAR(100) NOT NULL,
    vehicle_color VARCHAR(30) NOT NULL,
    plate_number VARCHAR(30) NOT NULL UNIQUE,
    vehicle_year SMALLINT NOT NULL,
    CONSTRAINT fk_vehicles_driver
        FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
);

CREATE TABLE IF NOT EXISTS trips (
    trip_id INT AUTO_INCREMENT PRIMARY KEY,
    passenger_id INT NOT NULL,
    driver_id INT NULL,
    pickup_location VARCHAR(150) NOT NULL,
    destination VARCHAR(150) NOT NULL,
    trip_date DATE,
    fare DECIMAL(10,2) NOT NULL,
    trip_status ENUM(
        'requested',
        'accepted',
        'in_progress',
        'completed',
        'cancelled'
    ) DEFAULT 'requested',
    CONSTRAINT fk_trips_passenger
        FOREIGN KEY (passenger_id) REFERENCES passengers(passenger_id),
    CONSTRAINT fk_trips_driver
        FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    CONSTRAINT chk_trip_fare CHECK (fare >= 0),
    CONSTRAINT chk_trip_locations CHECK (pickup_location <> destination)
);

CREATE TABLE IF NOT EXISTS payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    trip_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_method ENUM(
        'cash',
        'card',
        'bank_transfer',
        'wallet'
    ) NOT NULL,
    payment_status ENUM(
        'pending',
        'paid',
        'failed',
        'refunded'
    ) DEFAULT 'pending',
    payment_date DATE,
    transaction_reference VARCHAR(100) NOT NULL UNIQUE,
    CONSTRAINT fk_payments_trip
        FOREIGN KEY (trip_id) REFERENCES trips(trip_id),
    CONSTRAINT chk_payment_amount CHECK (amount >= 0)
);

-- ------------------------------------------------------------
-- 2. STORED PROCEDURES
-- ------------------------------------------------------------

DROP PROCEDURE IF EXISTS GetPassengerTripHistory;
DROP PROCEDURE IF EXISTS GetDriverTripSummary;

DELIMITER //

CREATE PROCEDURE GetPassengerTripHistory(
    IN passengerID INT
)
BEGIN
    SELECT
        t.trip_id,
        p.first_name,
        p.last_name,
        t.pickup_location,
        t.destination,
        t.trip_date,
        t.fare,
        t.trip_status,
        d.first_name AS driver_first_name,
        d.last_name AS driver_last_name
    FROM trips AS t
    JOIN passengers AS p
        ON t.passenger_id = p.passenger_id
    LEFT JOIN drivers AS d
        ON t.driver_id = d.driver_id
    WHERE t.passenger_id = passengerID
    ORDER BY t.trip_date DESC, t.trip_id DESC;
END //

CREATE PROCEDURE GetDriverTripSummary(
    IN driverID INT
)
BEGIN
    SELECT
        d.driver_id,
        d.first_name,
        d.last_name,
        COUNT(t.trip_id) AS total_completed_trips,
        COALESCE(SUM(t.fare), 0.00) AS total_earnings
    FROM drivers AS d
    LEFT JOIN trips AS t
        ON d.driver_id = t.driver_id
        AND t.trip_status = 'completed'
    WHERE d.driver_id = driverID
    GROUP BY
        d.driver_id,
        d.first_name,
        d.last_name;
END //

DELIMITER ;

-- ------------------------------------------------------------
-- 3. TRIGGERS
-- ------------------------------------------------------------

DROP TRIGGER IF EXISTS PreventPaymentForCancelledTrip;
DROP TRIGGER IF EXISTS UpdateDriverStatusOnTripStart;

DELIMITER //

CREATE TRIGGER PreventPaymentForCancelledTrip
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN
    DECLARE currentStatus VARCHAR(20);

    SELECT trip_status
    INTO currentStatus
    FROM trips
    WHERE trip_id = NEW.trip_id;

    IF currentStatus = 'cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Payment cannot be recorded for a cancelled trip';
    END IF;
END //

CREATE TRIGGER UpdateDriverStatusOnTripStart
AFTER UPDATE ON trips
FOR EACH ROW
BEGIN
    IF NEW.trip_status = 'in_progress'
       AND OLD.trip_status <> 'in_progress'
       AND NEW.driver_id IS NOT NULL THEN

        UPDATE drivers
        SET driver_status = 'busy'
        WHERE driver_id = NEW.driver_id;
    END IF;
END //

DELIMITER ;

-- ------------------------------------------------------------
-- 4. EXAMPLE QUERIES
-- Run these individually when demonstrating the project.
-- ------------------------------------------------------------

-- Check row counts in all five tables.
SELECT 'passengers' AS table_name, COUNT(*) AS total FROM passengers
UNION ALL
SELECT 'drivers', COUNT(*) FROM drivers
UNION ALL
SELECT 'vehicles', COUNT(*) FROM vehicles
UNION ALL
SELECT 'trips', COUNT(*) FROM trips
UNION ALL
SELECT 'payments', COUNT(*) FROM payments;

-- View passengers.
SELECT * FROM passengers;

-- View drivers and their vehicles.
SELECT
    d.driver_id,
    d.first_name,
    d.last_name,
    v.vehicle_model,
    v.plate_number
FROM drivers AS d
LEFT JOIN vehicles AS v
    ON d.driver_id = v.driver_id;

-- Join trips with passenger and driver details.
SELECT
    t.trip_id,
    p.first_name AS passenger_first_name,
    p.last_name AS passenger_last_name,
    d.first_name AS driver_first_name,
    d.last_name AS driver_last_name,
    t.pickup_location,
    t.destination,
    t.fare,
    t.trip_status
FROM trips AS t
JOIN passengers AS p
    ON t.passenger_id = p.passenger_id
LEFT JOIN drivers AS d
    ON t.driver_id = d.driver_id;

-- Aggregate completed trips and fares by driver.
SELECT
    driver_id,
    COUNT(*) AS completed_trips,
    SUM(fare) AS total_fares,
    AVG(fare) AS average_fare
FROM trips
WHERE trip_status = 'completed'
  AND driver_id IS NOT NULL
GROUP BY driver_id;

-- Stored procedure examples. Change IDs to IDs present in your data.
-- CALL GetPassengerTripHistory(3);
-- CALL GetDriverTripSummary(2);

-- Verify procedures and triggers.
SHOW PROCEDURE STATUS
WHERE Db = 'iniziro_ride_db';

SHOW TRIGGERS
FROM iniziro_ride_db;

-- ------------------------------------------------------------
-- 5. CRUD DEMONSTRATION TEMPLATES
-- Use a test record and a valid ID. Do not run DELETE on
-- production or important project records.
-- ------------------------------------------------------------

-- INSERT example:
-- INSERT INTO passengers
-- (first_name, last_name, email, phone, registration_date)
-- VALUES ('Test', 'Passenger', 'test.passenger@example.com',
--         '+254700000000', CURRENT_DATE);

-- UPDATE example:
-- UPDATE trips
-- SET trip_status = 'accepted'
-- WHERE trip_id = 1;

-- DELETE example:
-- DELETE FROM passengers
-- WHERE email = 'test.passenger@example.com';

-- SELECT example:
-- SELECT * FROM trips WHERE trip_status = 'completed';
