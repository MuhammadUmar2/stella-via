-- =====================================================================
--  Stella Via  ·  03_views.sql
--  The three views promised in the proposal (requirement 8).
-- =====================================================================
USE stella_via;

-- Rooms free today: not under maintenance and not held by an active booking
CREATE OR REPLACE VIEW view_available_rooms AS
SELECT r.room_id, r.room_number, rt.type_name, rt.price_per_night, rt.capacity
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE r.status <> 'maintenance'
  AND NOT EXISTS (
        SELECT 1 FROM booking b
        WHERE b.room_id = r.room_id
          AND b.status IN ('reserved','checked_in')
          AND CURDATE() >= b.checkin_date
          AND CURDATE() <  b.checkout_date
      );

-- Guests currently in the hotel
CREATE OR REPLACE VIEW view_current_guests AS
SELECT g.guest_id, g.full_name, g.phone, r.room_number, rt.type_name,
       b.booking_id, b.checkin_date, b.checkout_date
FROM booking b
JOIN guest g      ON g.guest_id = b.guest_id
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status = 'checked_in';

-- Money received per month
CREATE OR REPLACE VIEW view_monthly_revenue AS
SELECT DATE_FORMAT(p.paid_on, '%Y-%m') AS month,
       COUNT(*)                        AS payments,
       SUM(p.amount)                   AS revenue
FROM payment p
GROUP BY DATE_FORMAT(p.paid_on, '%Y-%m');

-- Try them
SELECT * FROM view_available_rooms;
SELECT * FROM view_current_guests;
SELECT * FROM view_monthly_revenue;
