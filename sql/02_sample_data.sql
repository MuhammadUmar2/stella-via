-- =====================================================================
--  Stella Via  ·  02_sample_data.sql
--  Realistic sample rows for testing queries. Run after 01_schema.sql.
--  password_hash values are placeholders, not real hashes.
-- =====================================================================
USE stella_via;

INSERT INTO department (dept_name) VALUES
  ('Front Desk'), ('Housekeeping'), ('Room Service'), ('Management');

INSERT INTO staff (full_name, department_id, role) VALUES
  ('Ayesha Siddiqui', 1, 'Receptionist'),
  ('Bilal Ahmed',     1, 'Receptionist'),
  ('Hina Raza',       2, 'Housekeeping Supervisor'),
  ('Kamran Iqbal',    3, 'Room Service Attendant'),
  ('Sana Malik',      4, 'Hotel Manager'),
  ('Usman Tariq',     1, 'Night Auditor');

INSERT INTO guest (full_name, phone, email, cnic, password_hash) VALUES
  ('Ali Hassan',      '03001234567', 'ali.hassan@example.com',    '42101-1234567-1', 'placeholder_hash_1'),
  ('Fatima Noor',     '03111234568', 'fatima.noor@example.com',   '42201-2345678-2', 'placeholder_hash_2'),
  ('Ahmed Khan',      '03211234569', 'ahmed.khan@example.com',    '35202-3456789-3', 'placeholder_hash_3'),
  ('Zainab Shah',     '03331234570', 'zainab.shah@example.com',   '61101-4567890-4', 'placeholder_hash_4'),
  ('Hamza Qureshi',   '03451234571', 'hamza.q@example.com',       '42301-5678901-5', 'placeholder_hash_5'),
  ('Maryam Javed',    '03021234572', 'maryam.javed@example.com',  '37405-6789012-6', 'placeholder_hash_6'),
  ('Omar Farooq',     '03151234573', 'omar.farooq@example.com',   '42401-7890123-7', 'placeholder_hash_7'),
  ('Nida Rehman',     '03241234574', 'nida.rehman@example.com',   NULL,              'placeholder_hash_8');

INSERT INTO room_type (type_name, price_per_night, capacity) VALUES
  ('Standard', 8000.00,  2),
  ('Deluxe',   12500.00, 2),
  ('Family',   16000.00, 4),
  ('Suite',    25000.00, 3);

INSERT INTO room (room_type_id, room_number, status) VALUES
  (1, '101', 'available'), (1, '102', 'occupied'),  (1, '103', 'available'), (1, '104', 'maintenance'),
  (2, '201', 'occupied'),  (2, '202', 'available'), (2, '203', 'available'),
  (3, '301', 'available'), (3, '302', 'occupied'),
  (4, '401', 'available'), (4, '402', 'available'), (4, '403', 'available');

INSERT INTO amenity (amenity_name) VALUES
  ('Wi-Fi'), ('Air Conditioning'), ('Mini Bar'), ('Smart TV'), ('Sea View'), ('Bathtub');

-- Every room has Wi-Fi and AC; higher types get more
INSERT INTO room_amenity (room_id, amenity_id)
  SELECT r.room_id, a.amenity_id FROM room r CROSS JOIN amenity a
  WHERE a.amenity_name IN ('Wi-Fi','Air Conditioning');
INSERT INTO room_amenity (room_id, amenity_id)
  SELECT r.room_id, a.amenity_id FROM room r CROSS JOIN amenity a
  WHERE r.room_type_id >= 2 AND a.amenity_name IN ('Smart TV','Mini Bar');
INSERT INTO room_amenity (room_id, amenity_id)
  SELECT r.room_id, a.amenity_id FROM room r CROSS JOIN amenity a
  WHERE r.room_type_id = 4 AND a.amenity_name IN ('Sea View','Bathtub');

INSERT INTO service (service_name, price) VALUES
  ('Laundry',        1200.00),
  ('Room Service',   2500.00),
  ('Airport Pickup', 3500.00),
  ('Late Checkout',  4000.00);

-- Past, current and upcoming stays (dates around Nov–Dec 2026)
INSERT INTO booking (guest_id, room_id, staff_id, checkin_date, checkout_date, status) VALUES
  (1, 1,  1,    '2026-11-01', '2026-11-04', 'checked_out'),   -- 1
  (2, 5,  2,    '2026-11-03', '2026-11-06', 'checked_out'),   -- 2
  (3, 10, 1,    '2026-11-05', '2026-11-08', 'checked_out'),   -- 3
  (1, 8,  6,    '2026-11-09', '2026-11-11', 'checked_out'),   -- 4
  (4, 2,  2,    '2026-11-12', '2026-11-16', 'checked_in'),    -- 5
  (5, 5,  1,    '2026-11-13', '2026-11-17', 'checked_in'),    -- 6
  (6, 9,  2,    '2026-11-14', '2026-11-18', 'checked_in'),    -- 7
  (7, 11, NULL, '2026-11-20', '2026-11-23', 'reserved'),      -- 8 (online booking)
  (1, 3,  1,    '2026-12-01', '2026-12-05', 'reserved'),      -- 9
  (8, 6,  NULL, '2026-11-18', '2026-11-20', 'cancelled'),     -- 10
  (2, 7,  6,    '2026-12-10', '2026-12-12', 'reserved');      -- 11

INSERT INTO service_usage (booking_id, service_id, quantity) VALUES
  (1, 1, 2), (1, 2, 1),
  (2, 3, 1), (2, 2, 2),
  (3, 2, 3), (3, 4, 1),
  (5, 1, 1),
  (6, 2, 2), (6, 3, 1),
  (7, 1, 3);

INSERT INTO payment (booking_id, amount, method, paid_on) VALUES
  (1, 10000.00, 'cash', '2026-11-01 14:10:00'),
  (1, 18900.00, 'card', '2026-11-04 11:30:00'),
  (2, 46000.00, 'card', '2026-11-06 12:00:00'),
  (3, 30000.00, 'card', '2026-11-05 15:20:00'),
  (3, 56500.00, 'card', '2026-11-08 10:45:00'),
  (4, 32000.00, 'cash', '2026-11-11 11:00:00'),
  (5, 10000.00, 'cash', '2026-11-12 13:00:00'),
  (6, 20000.00, 'card', '2026-11-13 16:40:00'),
  (7, 15000.00, 'card', '2026-11-14 12:15:00'),
  (8,  25000.00, 'card', '2026-11-10 21:05:00'),
  (9,  8000.00, 'cash', '2026-11-12 18:30:00');

-- Quick check: row count per table
SELECT 'department' AS tbl, COUNT(*) AS total_rows FROM department UNION ALL
SELECT 'staff',        COUNT(*) FROM staff        UNION ALL
SELECT 'guest',        COUNT(*) FROM guest        UNION ALL
SELECT 'room_type',    COUNT(*) FROM room_type    UNION ALL
SELECT 'room',         COUNT(*) FROM room         UNION ALL
SELECT 'amenity',      COUNT(*) FROM amenity      UNION ALL
SELECT 'room_amenity', COUNT(*) FROM room_amenity UNION ALL
SELECT 'booking',      COUNT(*) FROM booking      UNION ALL
SELECT 'service',      COUNT(*) FROM service      UNION ALL
SELECT 'service_usage',COUNT(*) FROM service_usage UNION ALL
SELECT 'payment',      COUNT(*) FROM payment;
