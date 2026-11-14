-- =====================================================================
--  Stella Via: Hotel Management System
--  01_schema.sql  ·  Creates the database and all 11 tables (MySQL 8)
--  Matches the team ER diagram: 1:N relationships, PK/FK, constraints.
--  Safe to re-run: it drops and rebuilds the stella_via database.
-- =====================================================================

DROP DATABASE IF EXISTS stella_via;
CREATE DATABASE stella_via
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE stella_via;

-- ---------------------------------------------------------------------
-- Staff module
-- ---------------------------------------------------------------------
CREATE TABLE department (
  dept_id    INT AUTO_INCREMENT PRIMARY KEY,
  dept_name  VARCHAR(50) NOT NULL UNIQUE
) ENGINE = InnoDB;

CREATE TABLE staff (
  staff_id       INT AUTO_INCREMENT PRIMARY KEY,
  full_name      VARCHAR(100) NOT NULL,
  department_id  INT NOT NULL,
  role           VARCHAR(40)  NOT NULL,
  CONSTRAINT fk_staff_department
    FOREIGN KEY (department_id) REFERENCES department(dept_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Guest module
-- ---------------------------------------------------------------------
CREATE TABLE guest (
  guest_id       INT AUTO_INCREMENT PRIMARY KEY,
  full_name      VARCHAR(100) NOT NULL,
  phone          VARCHAR(20)  NOT NULL UNIQUE,
  email          VARCHAR(100) NOT NULL UNIQUE,
  cnic           CHAR(15)     UNIQUE,              -- format 12345-1234567-1
  password_hash  VARCHAR(255) NOT NULL
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Room module
-- ---------------------------------------------------------------------
CREATE TABLE room_type (
  room_type_id     INT AUTO_INCREMENT PRIMARY KEY,
  type_name        VARCHAR(50)   NOT NULL UNIQUE,
  price_per_night  DECIMAL(10,2) NOT NULL,
  capacity         TINYINT       NOT NULL,
  CONSTRAINT chk_room_type_price    CHECK (price_per_night > 0),
  CONSTRAINT chk_room_type_capacity CHECK (capacity > 0)
) ENGINE = InnoDB;

CREATE TABLE room (
  room_id       INT AUTO_INCREMENT PRIMARY KEY,
  room_type_id  INT NOT NULL,
  room_number   VARCHAR(10) NOT NULL UNIQUE,
  status        ENUM('available','occupied','maintenance') NOT NULL DEFAULT 'available',
  CONSTRAINT fk_room_room_type
    FOREIGN KEY (room_type_id) REFERENCES room_type(room_type_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE amenity (
  amenity_id    INT AUTO_INCREMENT PRIMARY KEY,
  amenity_name  VARCHAR(50) NOT NULL UNIQUE
) ENGINE = InnoDB;

-- Bridge table: resolves the many-to-many between room and amenity
CREATE TABLE room_amenity (
  room_id     INT NOT NULL,
  amenity_id  INT NOT NULL,
  PRIMARY KEY (room_id, amenity_id),
  CONSTRAINT fk_ra_room
    FOREIGN KEY (room_id) REFERENCES room(room_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ra_amenity
    FOREIGN KEY (amenity_id) REFERENCES amenity(amenity_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Booking & billing module (booking is the hub)
-- ---------------------------------------------------------------------
CREATE TABLE booking (
  booking_id     INT AUTO_INCREMENT PRIMARY KEY,
  guest_id       INT  NOT NULL,
  room_id        INT  NOT NULL,
  staff_id       INT  NULL,                       -- NULL for online self-bookings
  checkin_date   DATE NOT NULL,
  checkout_date  DATE NOT NULL,
  status         ENUM('reserved','checked_in','checked_out','cancelled') NOT NULL DEFAULT 'reserved',
  CONSTRAINT chk_booking_dates CHECK (checkout_date > checkin_date),
  CONSTRAINT fk_booking_guest
    FOREIGN KEY (guest_id) REFERENCES guest(guest_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_room
    FOREIGN KEY (room_id) REFERENCES room(room_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_booking_staff
    FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE = InnoDB;

CREATE TABLE payment (
  payment_id  INT AUTO_INCREMENT PRIMARY KEY,
  booking_id  INT NOT NULL,
  amount      DECIMAL(10,2) NOT NULL,
  method      ENUM('cash','card') NOT NULL,
  paid_on     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_payment_amount CHECK (amount > 0),
  CONSTRAINT fk_payment_booking
    FOREIGN KEY (booking_id) REFERENCES booking(booking_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- Services module
-- ---------------------------------------------------------------------
CREATE TABLE service (
  service_id    INT AUTO_INCREMENT PRIMARY KEY,
  service_name  VARCHAR(60)   NOT NULL UNIQUE,
  price         DECIMAL(10,2) NOT NULL,
  CONSTRAINT chk_service_price CHECK (price > 0)
) ENGINE = InnoDB;

CREATE TABLE service_usage (
  usage_id    INT AUTO_INCREMENT PRIMARY KEY,
  booking_id  INT NOT NULL,
  service_id  INT NOT NULL,
  quantity    INT NOT NULL DEFAULT 1,
  CONSTRAINT chk_usage_quantity CHECK (quantity > 0),
  CONSTRAINT fk_usage_booking
    FOREIGN KEY (booking_id) REFERENCES booking(booking_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_usage_service
    FOREIGN KEY (service_id) REFERENCES service(service_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB;

-- Quick check: should list 11 tables
SHOW TABLES;
