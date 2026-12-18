CREATE DATABASE IF NOT EXISTS iniziro_ride_db;

USE iniziro_ride_db;


-- 1. CREATE TABLES

CREATE TABLE passengers (
    passenger_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(30) NOT NULL,
    registration_date DATE
);

CREATE TABLE drivers (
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

CREATE TABLE vehicles (
    vehicle_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_id INT NOT NULL,
    vehicle_model VARCHAR(100) NOT NULL,
    vehicle_color VARCHAR(30) NOT NULL,
    plate_number VARCHAR(30) NOT NULL UNIQUE,
    vehicle_year SMALLINT NOT NULL,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
);

CREATE TABLE trips (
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
    FOREIGN KEY (passenger_id) REFERENCES passengers(passenger_id),
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    CONSTRAINT chk_trip_fare CHECK (fare >= 0),
    CONSTRAINT chk_trip_locations CHECK (pickup_location <> destination)
);

CREATE TABLE payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    trip_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_method ENUM('cash', 'card', 'bank_transfer', 'wallet') NOT NULL,
    payment_status ENUM('pending', 'paid', 'failed', 'refunded')
        DEFAULT 'pending',
    payment_date DATE,
    transaction_reference VARCHAR(100) NOT NULL UNIQUE,
    FOREIGN KEY (trip_id) REFERENCES trips(trip_id),
    CONSTRAINT chk_payment_amount CHECK (amount >= 0)
);


-- 2. VIEW TABLE RECORDS

SELECT * FROM passengers;
SELECT * FROM drivers;
SELECT * FROM vehicles;
SELECT * FROM trips;
SELECT * FROM payments;


-- 3. COUNT RECORDS IN EACH TABLE

SELECT 'passengers' AS table_name, COUNT(*) AS total FROM passengers
UNION ALL
SELECT 'drivers', COUNT(*) FROM drivers
UNION ALL
SELECT 'vehicles', COUNT(*) FROM vehicles
UNION ALL
SELECT 'trips', COUNT(*) FROM trips
UNION ALL
SELECT 'payments', COUNT(*) FROM payments;


-- 4. SELECT QUERIES

SELECT * FROM passengers;
SELECT * FROM drivers;

SELECT * FROM trips
WHERE trip_status = 'completed';

SELECT * FROM payments
WHERE payment_status = 'paid';


-- 5. JOIN QUERIES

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
FROM trips t
JOIN passengers p
    ON t.passenger_id = p.passenger_id
LEFT JOIN drivers d
    ON t.driver_id = d.driver_id;

SELECT
    d.driver_id,
    d.first_name,
    d.last_name,
    v.vehicle_model,
    v.vehicle_color,
    v.plate_number
FROM drivers d
JOIN vehicles v
    ON d.driver_id = v.driver_id;

SELECT
    p.payment_id,
    t.trip_id,
    t.pickup_location,
    t.destination,
    p.amount,
    p.payment_method,
    p.payment_status
FROM payments p
JOIN trips t
    ON p.trip_id = t.trip_id;


-- 6. AGGREGATE QUERIES

SELECT COUNT(*) AS total_passengers
FROM passengers;

SELECT COUNT(*) AS total_drivers
FROM drivers;

SELECT
    COUNT(*) AS total_completed_trips,
    SUM(fare) AS total_fares,
    AVG(fare) AS average_fare
FROM trips
WHERE trip_status = 'completed';

SELECT
    driver_id,
    COUNT(*) AS completed_trips,
    SUM(fare) AS total_earnings
FROM trips
WHERE trip_status = 'completed'
AND driver_id IS NOT NULL
GROUP BY driver_id;

SELECT
    payment_method,
    COUNT(*) AS total_payments,
    SUM(amount) AS total_amount
FROM payments
GROUP BY payment_method;



-- 8. STORED PROCEDURE 1: GET PASSENGER TRIP HISTORY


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
    FROM trips t
    JOIN passengers p
        ON t.passenger_id = p.passenger_id
    LEFT JOIN drivers d
        ON t.driver_id = d.driver_id
    WHERE t.passenger_id = passengerID;
END //

DELIMITER ;

CALL GetPassengerTripHistory(3);


-- 9. STORED PROCEDURE 2: GET DRIVER COMPLETED TRIPS AND EARNINGS



DELIMITER //

CREATE PROCEDURE GetDriverTripSummary(
    IN driverID INT
)
BEGIN
    SELECT
        d.driver_id,
        d.first_name,
        d.last_name,
        COUNT(t.trip_id) AS total_trips,
        COALESCE(SUM(t.fare), 0) AS total_earnings
    FROM drivers d
    LEFT JOIN trips t
        ON d.driver_id = t.driver_id
        AND t.trip_status = 'completed'
    WHERE d.driver_id = driverID
    GROUP BY
        d.driver_id,
        d.first_name,
        d.last_name;
END //

DELIMITER ;

CALL GetDriverTripSummary(1);


-- 10. TRIGGER 1: PREVENT PAYMENT FOR CANCELLED TRIPS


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

DELIMITER ;


-- 11. TRIGGER 2: UPDATE DRIVER STATUS WHEN TRIP STARTS


DELIMITER //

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


