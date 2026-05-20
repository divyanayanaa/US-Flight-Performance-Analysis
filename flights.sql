DROP DATABASE IF EXISTS flights_db;
CREATE DATABASE flights_db;
USE flights_db;

-- Created airlines table
CREATE TABLE airlines (
    airline_id VARCHAR(10) PRIMARY KEY,
    airline_name VARCHAR(100)
);

-- Created airports table
CREATE TABLE airports (
    airport_code VARCHAR(10) PRIMARY KEY,
    airport_name VARCHAR(100),
    city VARCHAR(100),
    state VARCHAR(100)
);

-- Created flights table
CREATE TABLE flights (
    flight_id INT AUTO_INCREMENT PRIMARY KEY,
    airline_id VARCHAR(10),
    flight_number VARCHAR(10),
    origin_airport_code VARCHAR(10),
    destination_airport_code VARCHAR(10),
    scheduled_departure VARCHAR(50),
    actual_departure VARCHAR(50),
    departure_delay INT,
    scheduled_arrival VARCHAR(50),
    actual_arrival VARCHAR(50),
    arrival_delay INT,
    airline_delay INT,
    late_aircraft_delay INT,
    weather_delay INT,
    FOREIGN KEY (airline_id) REFERENCES airlines(airline_id),
    FOREIGN KEY (origin_airport_code) REFERENCES airports(airport_code),
    FOREIGN KEY (destination_airport_code) REFERENCES airports(airport_code)
);
-- Loaded data into flights table
LOAD DATA LOCAL INFILE 'C:/DA/labmentix/flights/flights.csv'
INTO TABLE flights
CHARACTER SET latin1
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    @year,
    @month,
    @flight_date,
    @day,
    @day_of_week,
    @airline_name,
    airline_id,
    flight_number,
    origin_airport_code,
    @origin_airport_name,
    destination_airport_code,
    @rest1,
    scheduled_departure,
    @rest2,
    actual_departure,
    @departure_delay,
    @rest3,@rest4,@rest5,@rest6,@rest7,@rest8,@rest9,@rest10,
    @rest11,@rest12,
    scheduled_arrival,
    @rest13,
    actual_arrival,
    @arrival_delay,
    @rest14,@rest15,@rest16,@rest17,
    @airline_delay,
    @rest18,
    @late_aircraft_delay,
    @weather_delay
)
SET
departure_delay = NULLIF(@departure_delay, 'NULL'),
arrival_delay = NULLIF(@arrival_delay, 'NULL'),
airline_delay = NULLIF(@airline_delay, 'NULL'),
late_aircraft_delay = NULLIF(@late_aircraft_delay, 'NULL'),
weather_delay = NULLIF(@weather_delay, 'NULL');

-- Data Cleaning, Preparation & Integration

-- Converted string time fields to datetime (assuming YYYY-MM-DD HH:MM:SS format)
ALTER TABLE flights ADD COLUMN flight_date DATE;
SET SQL_SAFE_UPDATES = 0;
UPDATE flights SET flight_date = DATE(scheduled_departure);

ALTER TABLE flights ADD COLUMN scheduled_departure_dt DATETIME;
ALTER TABLE flights ADD COLUMN actual_departure_dt DATETIME;
ALTER TABLE flights ADD COLUMN scheduled_arrival_dt DATETIME;
ALTER TABLE flights ADD COLUMN actual_arrival_dt DATETIME;

UPDATE flights SET 
    scheduled_departure_dt = STR_TO_DATE(scheduled_departure, '%Y-%m-%d %H:%i:%s'),
    actual_departure_dt = STR_TO_DATE(actual_departure, '%Y-%m-%d %H:%i:%s'),
    scheduled_arrival_dt = STR_TO_DATE(scheduled_arrival, '%Y-%m-%d %H:%i:%s'),
    actual_arrival_dt = STR_TO_DATE(actual_arrival, '%Y-%m-%d %H:%i:%s');

-- Handled NULLs: replace NULL delays with 0
UPDATE flights SET
    departure_delay = IFNULL(departure_delay, 0),
    arrival_delay = IFNULL(arrival_delay, 0),
    airline_delay = IFNULL(airline_delay, 0),
    late_aircraft_delay = IFNULL(late_aircraft_delay, 0),
    weather_delay = IFNULL(weather_delay, 0);

-- Integration and EDA View

CREATE OR REPLACE VIEW flight_analysis_view AS
SELECT 
    f.flight_id,
    f.flight_number,
    f.flight_date,
    a.airline_name,
    ao.airport_name AS origin_airport_name,
    ao.city AS origin_city,
    ao.state AS origin_state,
    ad.airport_name AS destination_airport_name,
    ad.city AS destination_city,
    ad.state AS destination_state,
    f.scheduled_departure_dt,
    f.actual_departure_dt,
    f.scheduled_arrival_dt,
    f.actual_arrival_dt,
    f.departure_delay,
    f.arrival_delay,
    f.airline_delay,
    f.late_aircraft_delay,
    f.weather_delay
FROM flights f
JOIN airlines a ON f.airline_id = a.airline_id
JOIN airports ao ON f.origin_airport_code = ao.airport_code
JOIN airports ad ON f.destination_airport_code = ad.airport_code;

-- Total Flights
SELECT COUNT(*) AS total_flights FROM flights;

-- Avg Delay
SELECT 
    AVG(arrival_delay) AS avg_arrival_delay,
    AVG(departure_delay) AS avg_departure_delay
FROM flights;

-- On-Time Performance (arrival delay <= 15 min)
SELECT 
    COUNT(*) AS on_time_flights,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM flights), 2) AS otp_percentage
FROM flights
WHERE arrival_delay <= 15;

-- Delay distribution
SELECT 
    AVG(airline_delay) AS avg_airline_delay,
    AVG(weather_delay) AS avg_weather_delay,
    AVG(late_aircraft_delay) AS avg_late_aircraft_delay
FROM flights;

-- Delay by airline
SELECT airline_name, AVG(arrival_delay) AS avg_arrival_delay
FROM flight_analysis_view
GROUP BY airline_name;
