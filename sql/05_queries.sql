-- =====================================================================
--  Stella Via  ·  05_queries.sql
--  32 queries for requirements 6 and 7:
--    A. Basic retrieval (Q1–Q5)       B. JOINs (Q6–Q13)
--    C. Subqueries (Q14–Q21)          D. Aggregates, GROUP BY, HAVING (Q22–Q32)
--  Run after 01_schema.sql and 02_sample_data.sql.
--  Tip: run one query at a time with Ctrl+Enter and screenshot its result.
-- =====================================================================
USE stella_via;


-- =====================================================================
-- A. BASIC RETRIEVAL
-- =====================================================================

-- Q1. Which rooms are under maintenance?
SELECT room_number, status
FROM room
WHERE status = 'maintenance';

-- Q2. Room types from most to least expensive
SELECT type_name, price_per_night, capacity
FROM room_type
ORDER BY price_per_night DESC;

-- Q3. Guests who have not given a CNIC
SELECT guest_id, full_name, phone, email
FROM guest
WHERE cnic IS NULL;

-- Q4. Bookings that check in during December 2026
SELECT booking_id, guest_id, room_id, checkin_date, checkout_date, status
FROM booking
WHERE checkin_date BETWEEN '2026-12-01' AND '2026-12-31'
ORDER BY checkin_date;

-- Q5. Services that cost between Rs 1,000 and Rs 3,000
SELECT service_name, price
FROM service
WHERE price BETWEEN 1000 AND 3000
ORDER BY price;


-- =====================================================================
-- B. JOINS
-- =====================================================================

-- Q6. Every room with its type, nightly price and capacity (INNER JOIN)
SELECT r.room_number, rt.type_name, rt.price_per_night, rt.capacity, r.status
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
ORDER BY r.room_number;

-- Q7. Every booking with guest, room and the staff member who handled it
--     (LEFT JOIN keeps online bookings that have no staff member)
SELECT b.booking_id, g.full_name AS guest, r.room_number,
       COALESCE(s.full_name, 'Online booking') AS handled_by,
       b.checkin_date, b.checkout_date, b.status
FROM booking b
JOIN guest g     ON g.guest_id = b.guest_id
JOIN room r      ON r.room_id = b.room_id
LEFT JOIN staff s ON s.staff_id = b.staff_id
ORDER BY b.checkin_date;

-- Q8. Amenities offered in each room (three-table join through the bridge table)
SELECT r.room_number, rt.type_name,
       GROUP_CONCAT(a.amenity_name ORDER BY a.amenity_name SEPARATOR ', ') AS amenities
FROM room r
JOIN room_type rt    ON rt.room_type_id = r.room_type_id
JOIN room_amenity ra ON ra.room_id = r.room_id
JOIN amenity a       ON a.amenity_id = ra.amenity_id
GROUP BY r.room_id, r.room_number, rt.type_name
ORDER BY r.room_number;

-- Q9. Staff members with their department
SELECT s.staff_id, s.full_name, s.role, d.dept_name
FROM staff s
JOIN department d ON d.dept_id = s.department_id
ORDER BY d.dept_name, s.full_name;

-- Q10. Rooms that have a sea view
SELECT r.room_number, rt.type_name, rt.price_per_night
FROM room r
JOIN room_type rt    ON rt.room_type_id = r.room_type_id
JOIN room_amenity ra ON ra.room_id = r.room_id
JOIN amenity a       ON a.amenity_id = ra.amenity_id
WHERE a.amenity_name = 'Sea View';

-- Q11. Services charged to each booking, with the line total
SELECT su.booking_id, g.full_name AS guest, sv.service_name, su.quantity,
       sv.price, su.quantity * sv.price AS line_total
FROM service_usage su
JOIN service sv ON sv.service_id = su.service_id
JOIN booking b  ON b.booking_id = su.booking_id
JOIN guest g    ON g.guest_id = b.guest_id
ORDER BY su.booking_id;

-- Q12. All guests and their bookings, including guests with no bookings (LEFT JOIN)
SELECT g.full_name, b.booking_id, b.checkin_date, b.status
FROM guest g
LEFT JOIN booking b ON b.guest_id = g.guest_id
ORDER BY g.full_name, b.checkin_date;

-- Q13. Every payment with the guest, room and booking dates (four-table join)
SELECT p.payment_id, g.full_name AS guest, r.room_number,
       b.checkin_date, b.checkout_date, p.amount, p.method, p.paid_on
FROM payment p
JOIN booking b ON b.booking_id = p.booking_id
JOIN guest g   ON g.guest_id = b.guest_id
JOIN room r    ON r.room_id = b.room_id
ORDER BY p.paid_on;


-- =====================================================================
-- C. SUBQUERIES
-- =====================================================================

-- Q14. Rooms free for a stay from 20 to 23 November 2026 (NOT EXISTS)
--      Two stays overlap when one starts before the other ends and ends after it starts.
SELECT r.room_number, rt.type_name, rt.price_per_night
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE r.status <> 'maintenance'
  AND NOT EXISTS (
        SELECT 1 FROM booking b
        WHERE b.room_id = r.room_id
          AND b.status IN ('reserved', 'checked_in')
          AND b.checkin_date  < '2026-11-23'
          AND b.checkout_date > '2026-11-20')
ORDER BY r.room_number;

-- Q15. Guests with no upcoming reservation, to target with offers (NOT IN)
SELECT guest_id, full_name, email
FROM guest
WHERE guest_id NOT IN (SELECT guest_id FROM booking WHERE status = 'reserved');

-- Q16. The most expensive room type (scalar subquery)
SELECT type_name, price_per_night
FROM room_type
WHERE price_per_night = (SELECT MAX(price_per_night) FROM room_type);

-- Q17. Staff who handled more bookings than the average staff member (derived table)
SELECT s.full_name, COUNT(b.booking_id) AS bookings_handled
FROM staff s
JOIN booking b ON b.staff_id = s.staff_id
GROUP BY s.staff_id, s.full_name
HAVING COUNT(b.booking_id) > (
        SELECT AVG(cnt) FROM (
            SELECT COUNT(booking_id) AS cnt
            FROM booking
            WHERE staff_id IS NOT NULL
            GROUP BY staff_id) AS per_staff);

-- Q18. Guests who used the Airport Pickup service (IN subquery)
SELECT full_name, phone
FROM guest
WHERE guest_id IN (
        SELECT b.guest_id
        FROM booking b
        JOIN service_usage su ON su.booking_id = b.booking_id
        JOIN service sv       ON sv.service_id = su.service_id
        WHERE sv.service_name = 'Airport Pickup');

-- Q19. Rooms that have never been booked (NOT EXISTS)
SELECT r.room_number, rt.type_name
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE NOT EXISTS (SELECT 1 FROM booking b WHERE b.room_id = r.room_id);

-- Q20. Bookings whose service charges are above the average per booking (correlated)
SELECT b.booking_id, g.full_name,
       (SELECT SUM(su.quantity * sv.price)
        FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
        WHERE su.booking_id = b.booking_id) AS service_charges
FROM booking b
JOIN guest g ON g.guest_id = b.guest_id
WHERE (SELECT SUM(su.quantity * sv.price)
       FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
       WHERE su.booking_id = b.booking_id)
      > (SELECT AVG(total) FROM (
            SELECT SUM(su.quantity * sv.price) AS total
            FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
            GROUP BY su.booking_id) AS per_booking)
ORDER BY service_charges DESC;

-- Q21. The full bill for each booking: room + services, amount paid and balance
--      (subqueries in SELECT avoid double-counting rows that a plain join would repeat)
SELECT b.booking_id, g.full_name AS guest, r.room_number,
       DATEDIFF(b.checkout_date, b.checkin_date) AS nights,
       DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night AS room_charges,
       COALESCE((SELECT SUM(su.quantity * sv.price)
                 FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
                 WHERE su.booking_id = b.booking_id), 0) AS service_charges,
       COALESCE((SELECT SUM(p.amount) FROM payment p
                 WHERE p.booking_id = b.booking_id), 0) AS paid,
       DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night
       + COALESCE((SELECT SUM(su.quantity * sv.price)
                   FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
                   WHERE su.booking_id = b.booking_id), 0)
       - COALESCE((SELECT SUM(p.amount) FROM payment p
                   WHERE p.booking_id = b.booking_id), 0) AS balance_due
FROM booking b
JOIN guest g      ON g.guest_id = b.guest_id
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status <> 'cancelled'
ORDER BY b.booking_id;


-- =====================================================================
-- D. AGGREGATES, GROUP BY AND HAVING
-- =====================================================================

-- Q22. Money received by payment method
SELECT method, COUNT(*) AS payments, SUM(amount) AS total_received
FROM payment
GROUP BY method;

-- Q23. Number of bookings in each status
SELECT status, COUNT(*) AS bookings
FROM booking
GROUP BY status
ORDER BY bookings DESC;

-- Q24. Room revenue earned by each room type (cancelled bookings excluded)
SELECT rt.type_name,
       COUNT(b.booking_id) AS bookings,
       SUM(DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night) AS room_revenue
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status <> 'cancelled'
GROUP BY rt.room_type_id, rt.type_name
ORDER BY room_revenue DESC;

-- Q25. Most used service by quantity
SELECT sv.service_name, SUM(su.quantity) AS times_used,
       SUM(su.quantity * sv.price) AS income
FROM service_usage su
JOIN service sv ON sv.service_id = su.service_id
GROUP BY sv.service_id, sv.service_name
ORDER BY times_used DESC
LIMIT 1;

-- Q26. Average, shortest and longest stay in nights
SELECT ROUND(AVG(DATEDIFF(checkout_date, checkin_date)), 2) AS avg_nights,
       MIN(DATEDIFF(checkout_date, checkin_date))           AS shortest,
       MAX(DATEDIFF(checkout_date, checkin_date))           AS longest
FROM booking
WHERE status <> 'cancelled';

-- Q27. Bookings handled by each staff member, with their department
SELECT d.dept_name, s.full_name, COUNT(b.booking_id) AS bookings_handled
FROM staff s
JOIN department d   ON d.dept_id = s.department_id
LEFT JOIN booking b ON b.staff_id = s.staff_id
GROUP BY d.dept_name, s.staff_id, s.full_name
ORDER BY bookings_handled DESC;

-- Q28. Bookings per check-in month
SELECT DATE_FORMAT(checkin_date, '%Y-%m') AS month, COUNT(*) AS bookings
FROM booking
GROUP BY DATE_FORMAT(checkin_date, '%Y-%m')
ORDER BY month;

-- Q29. Returning guests: guests with 2 or more bookings (HAVING)
SELECT g.full_name, COUNT(b.booking_id) AS bookings
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
GROUP BY g.guest_id, g.full_name
HAVING COUNT(b.booking_id) >= 2
ORDER BY bookings DESC;

-- Q30. Room types that earned more than Rs 100,000 in room charges (HAVING)
SELECT rt.type_name,
       SUM(DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night) AS room_revenue
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.status <> 'cancelled'
GROUP BY rt.room_type_id, rt.type_name
HAVING room_revenue > 100000
ORDER BY room_revenue DESC;

-- Q31. Total spent by each guest across all stays (payments received)
SELECT g.full_name, COUNT(DISTINCT b.booking_id) AS stays, SUM(p.amount) AS total_paid
FROM guest g
JOIN booking b ON b.guest_id = g.guest_id
JOIN payment p ON p.booking_id = b.booking_id
GROUP BY g.guest_id, g.full_name
ORDER BY total_paid DESC;

-- Q32. Number of rooms in each status, per room type (GROUP BY two columns)
SELECT rt.type_name, r.status, COUNT(*) AS rooms
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
GROUP BY rt.type_name, r.status
ORDER BY rt.type_name, r.status;
