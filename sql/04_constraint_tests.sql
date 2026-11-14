-- =====================================================================
--  Stella Via  ·  04_constraint_tests.sql
--  Each statement below SHOULD FAIL. Run them one at a time
--  (Ctrl+Enter in Workbench) and note the error for your test log.
-- =====================================================================
USE stella_via;

-- 1. CHECK (checkout_date > checkin_date)  -> Error 3819
INSERT INTO booking (guest_id, room_id, checkin_date, checkout_date)
VALUES (1, 1, '2026-12-10', '2026-12-08');

-- 2. CHECK (price_per_night > 0)  -> Error 3819
INSERT INTO room_type (type_name, price_per_night, capacity) VALUES ('Broken', -500, 2);

-- 3. UNIQUE email  -> Error 1062 (duplicate entry)
INSERT INTO guest (full_name, phone, email, password_hash)
VALUES ('Copy Ali', '03009999999', 'ali.hassan@example.com', 'x');

-- 4. FOREIGN KEY: guest 999 does not exist  -> Error 1452
INSERT INTO booking (guest_id, room_id, checkin_date, checkout_date)
VALUES (999, 1, '2026-12-10', '2026-12-12');

-- 5. ON DELETE RESTRICT: a guest with bookings cannot be deleted  -> Error 1451
DELETE FROM guest WHERE guest_id = 1;

-- 6. NOT NULL  -> Error 1048
INSERT INTO service (service_name, price) VALUES (NULL, 100);
