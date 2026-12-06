// Home page: all rooms, or only the rooms free for the chosen dates (Q14).
const express = require('express');
const db = require('../db');
const router = express.Router();

const isDate = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s || '');

router.get('/', async (req, res, next) => {
  try {
    const { checkin, checkout } = req.query;
    const guests = Number(req.query.guests) || 1;
    let error = null;
    let searching = false;

    let where = '';
    const params = [];

    if (checkin || checkout) {
      if (!isDate(checkin) || !isDate(checkout)) {
        error = 'Choose both a check-in and a check-out date.';
      } else if (checkout <= checkin) {
        error = 'Check-out must be after check-in.';
      } else {
        searching = true;
        // Same overlap rule as Q14: a booking clashes if it starts before
        // our check-out and ends after our check-in.
        where = `
          WHERE r.status <> 'maintenance'
            AND rt.capacity >= ?
            AND NOT EXISTS (
              SELECT 1 FROM booking b
              WHERE b.room_id = r.room_id
                AND b.status IN ('reserved', 'checked_in')
                AND b.checkin_date  < ?
                AND b.checkout_date > ?)`;
        params.push(guests, checkout, checkin);
      }
    }

    const [rooms] = await db.query(
      `SELECT r.room_id, r.room_number, r.status,
              rt.type_name, rt.price_per_night, rt.capacity,
              GROUP_CONCAT(a.amenity_name ORDER BY a.amenity_name SEPARATOR ', ') AS amenities
       FROM room r
       JOIN room_type rt         ON rt.room_type_id = r.room_type_id
       LEFT JOIN room_amenity ra ON ra.room_id = r.room_id
       LEFT JOIN amenity a       ON a.amenity_id = ra.amenity_id
       ${where}
       GROUP BY r.room_id, r.room_number, r.status, rt.type_name, rt.price_per_night, rt.capacity
       ORDER BY rt.price_per_night, r.room_number`,
      params
    );

    let nights = 0;
    if (searching) {
      nights = Math.round((new Date(checkout) - new Date(checkin)) / 86400000);
    }

    res.render('rooms', {
      title: 'Rooms',
      rooms, error, searching, nights,
      form: { checkin: checkin || '', checkout: checkout || '', guests }
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
