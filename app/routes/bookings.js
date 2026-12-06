// "My bookings": the logged-in guest's stays and bill for each (based on Q21).
const express = require('express');
const db = require('../db');
const router = express.Router();

function requireLogin(req, res, next) {
  if (!req.session.guest) return res.redirect('/login');
  next();
}

router.get('/my-bookings', requireLogin, async (req, res, next) => {
  try {
    const [bookings] = await db.query(
      `SELECT b.booking_id, b.checkin_date, b.checkout_date, b.status,
              r.room_number, rt.type_name,
              DATEDIFF(b.checkout_date, b.checkin_date) AS nights,
              DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night AS room_charges,
              COALESCE((SELECT SUM(su.quantity * sv.price)
                        FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
                        WHERE su.booking_id = b.booking_id), 0) AS service_charges,
              COALESCE((SELECT SUM(p.amount) FROM payment p
                        WHERE p.booking_id = b.booking_id), 0) AS paid
       FROM booking b
       JOIN room r       ON r.room_id = b.room_id
       JOIN room_type rt ON rt.room_type_id = r.room_type_id
       WHERE b.guest_id = ?
       ORDER BY b.checkin_date DESC`,
      [req.session.guest.id]
    );

    for (const b of bookings) {
      b.total = Number(b.room_charges) + Number(b.service_charges);
      b.balance = b.status === 'cancelled' ? 0 : b.total - Number(b.paid);
    }

    res.render('my-bookings', { title: 'My bookings', bookings });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
