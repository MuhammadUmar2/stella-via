// Staff side: log in, dashboard, booking desk (services, payments, check-in/out),
// room status and reports. Every page here needs a staff login.
const express = require('express');
const db = require('../db');
const router = express.Router();

const PASSCODE = process.env.STAFF_PASSCODE || 'stella-staff';

function requireStaff(req, res, next) {
  if (!req.session.staff) return res.redirect('/staff/login');
  next();
}
function flash(req, type, msg) { req.session.flash = { type, msg }; }

// ---------- Log in / out ----------
// The schema has no staff password column, so staff pick their name and
// enter the shared staff passcode from .env.
router.get('/staff/login', async (req, res, next) => {
  try {
    const [staff] = await db.query(
      `SELECT s.staff_id, s.full_name, s.role, d.dept_name
       FROM staff s JOIN department d ON d.dept_id = s.department_id
       ORDER BY d.dept_name, s.full_name`);
    res.render('staff/login', { title: 'Staff log in', staff, error: null, chosen: '' });
  } catch (err) { next(err); }
});

router.post('/staff/login', async (req, res, next) => {
  try {
    const [rows] = await db.query(
      'SELECT staff_id, full_name, role FROM staff WHERE staff_id = ?', [req.body.staff_id]);
    if (!rows[0] || req.body.passcode !== PASSCODE) {
      const [staff] = await db.query(
        `SELECT s.staff_id, s.full_name, s.role, d.dept_name
         FROM staff s JOIN department d ON d.dept_id = s.department_id
         ORDER BY d.dept_name, s.full_name`);
      return res.status(401).render('staff/login', {
        title: 'Staff log in', staff, error: 'Choose your name and enter the correct staff passcode.', chosen: req.body.staff_id });
    }
    req.session.staff = { id: rows[0].staff_id, name: rows[0].full_name, role: rows[0].role };
    res.redirect('/staff');
  } catch (err) { next(err); }
});

router.post('/staff/logout', (req, res) => {
  delete req.session.staff;
  res.redirect('/staff/login');
});

// ---------- Dashboard ----------
router.get('/staff', requireStaff, async (req, res, next) => {
  try {
    const [statusRows] = await db.query('SELECT status, COUNT(*) AS n FROM room GROUP BY status');
    const counts = { available: 0, occupied: 0, maintenance: 0 };
    statusRows.forEach((r) => { counts[r.status] = r.n; });

    // Uses the view from 03_views.sql
    const [inHouse] = await db.query(
      'SELECT * FROM view_current_guests ORDER BY checkout_date, room_number');

    const [arrivals] = await db.query(
      `SELECT b.booking_id, g.full_name, r.room_number, rt.type_name, b.checkin_date, b.checkout_date
       FROM booking b
       JOIN guest g      ON g.guest_id = b.guest_id
       JOIN room r       ON r.room_id = b.room_id
       JOIN room_type rt ON rt.room_type_id = r.room_type_id
       WHERE b.status = 'reserved'
       ORDER BY b.checkin_date`);

    const [recent] = await db.query(
      `SELECT b.booking_id, g.full_name, r.room_number, b.checkin_date, b.checkout_date, b.status
       FROM booking b
       JOIN guest g ON g.guest_id = b.guest_id
       JOIN room r  ON r.room_id = b.room_id
       WHERE b.status IN ('checked_out', 'cancelled')
       ORDER BY b.checkout_date DESC
       LIMIT 8`);

    res.render('staff/dashboard', { title: 'Staff dashboard', counts, inHouse, arrivals, recent });
  } catch (err) { next(err); }
});

// ---------- Booking desk ----------
async function loadBill(bookingId) {
  const [rows] = await db.query(
    `SELECT b.*, g.full_name, g.phone, g.email, r.room_number, r.room_id, rt.type_name, rt.price_per_night,
            s.full_name AS staff_name,
            DATEDIFF(b.checkout_date, b.checkin_date) AS nights,
            DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night AS room_charges
     FROM booking b
     JOIN guest g      ON g.guest_id = b.guest_id
     JOIN room r       ON r.room_id = b.room_id
     JOIN room_type rt ON rt.room_type_id = r.room_type_id
     LEFT JOIN staff s ON s.staff_id = b.staff_id
     WHERE b.booking_id = ?`, [bookingId]);
  const booking = rows[0];
  if (!booking) return null;

  const [services] = await db.query(
    `SELECT su.usage_id, sv.service_name, su.quantity, sv.price, su.quantity * sv.price AS line_total
     FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
     WHERE su.booking_id = ? ORDER BY su.usage_id`, [bookingId]);
  const [payments] = await db.query(
    'SELECT payment_id, amount, method, paid_on FROM payment WHERE booking_id = ? ORDER BY paid_on', [bookingId]);

  const serviceTotal = services.reduce((t, s) => t + Number(s.line_total), 0);
  const paid = payments.reduce((t, p) => t + Number(p.amount), 0);
  const total = Number(booking.room_charges) + serviceTotal;
  return { booking, services, payments, serviceTotal, paid, total, balance: total - paid };
}

router.get('/staff/bookings/:id', requireStaff, async (req, res, next) => {
  try {
    const bill = await loadBill(req.params.id);
    if (!bill) return res.status(404).render('error', { title: 'Booking not found', message: 'There is no booking with that number.' });
    const [serviceList] = await db.query('SELECT service_id, service_name, price FROM service ORDER BY service_name');
    res.render('staff/booking', { title: `Booking #${bill.booking.booking_id}`, ...bill, serviceList });
  } catch (err) { next(err); }
});

router.post('/staff/bookings/:id/services', requireStaff, async (req, res, next) => {
  const id = req.params.id;
  const qty = Number(req.body.quantity);
  try {
    const bill = await loadBill(id);
    if (!bill) return res.redirect('/staff');
    if (!['reserved', 'checked_in'].includes(bill.booking.status)) {
      flash(req, 'error', 'Services can only be added to a reserved or checked-in booking.');
    } else if (!Number.isInteger(qty) || qty < 1) {
      flash(req, 'error', 'Quantity must be a whole number of 1 or more.');
    } else {
      await db.query('INSERT INTO service_usage (booking_id, service_id, quantity) VALUES (?, ?, ?)',
        [id, req.body.service_id, qty]);
      flash(req, 'ok', 'Service added to the bill.');
    }
    res.redirect(`/staff/bookings/${id}`);
  } catch (err) { next(err); }
});

router.post('/staff/bookings/:id/payments', requireStaff, async (req, res, next) => {
  const id = req.params.id;
  const amount = Number(req.body.amount);
  try {
    const bill = await loadBill(id);
    if (!bill) return res.redirect('/staff');
    if (bill.booking.status === 'cancelled') {
      flash(req, 'error', 'This booking is cancelled, so no payment can be recorded.');
    } else if (!(amount > 0)) {
      flash(req, 'error', 'Amount must be more than 0.');
    } else if (amount > bill.balance) {
      flash(req, 'error', `That is more than the balance due of Rs ${bill.balance.toLocaleString('en-PK')}.`);
    } else if (!['cash', 'card'].includes(req.body.method)) {
      flash(req, 'error', 'Choose cash or card.');
    } else {
      await db.query('INSERT INTO payment (booking_id, amount, method) VALUES (?, ?, ?)',
        [id, amount, req.body.method]);
      flash(req, 'ok', 'Payment recorded.');
    }
    res.redirect(`/staff/bookings/${id}`);
  } catch (err) { next(err); }
});

// Check-in and check-out each change two tables (booking and room),
// so they run inside a transaction: both changes happen, or neither does.
async function changeStay(bookingId, from, to, roomStatus, staffId) {
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.query(
      `UPDATE booking SET status = ?, staff_id = COALESCE(staff_id, ?)
       WHERE booking_id = ? AND status = ?`, [to, staffId, bookingId, from]);
    if (result.affectedRows !== 1) throw new Error('Booking is not in the right state.');
    await conn.query(
      'UPDATE room SET status = ? WHERE room_id = (SELECT room_id FROM booking WHERE booking_id = ?)',
      [roomStatus, bookingId]);
    await conn.commit();
    return true;
  } catch (err) {
    await conn.rollback();
    return false;
  } finally {
    conn.release();
  }
}

router.post('/staff/bookings/:id/checkin', requireStaff, async (req, res, next) => {
  const id = req.params.id;
  try {
    const bill = await loadBill(id);
    if (!bill) return res.redirect('/staff');
    const [busy] = await db.query(
      "SELECT 1 FROM booking WHERE room_id = ? AND status = 'checked_in' AND booking_id <> ?",
      [bill.booking.room_id, id]);
    if (busy.length) {
      flash(req, 'error', `Room ${bill.booking.room_number} still has a guest checked in. Check them out first.`);
    } else if (await changeStay(id, 'reserved', 'checked_in', 'occupied', req.session.staff.id)) {
      flash(req, 'ok', `${bill.booking.full_name} is checked in to room ${bill.booking.room_number}.`);
    } else {
      flash(req, 'error', 'Only a reserved booking can be checked in.');
    }
    res.redirect(`/staff/bookings/${id}`);
  } catch (err) { next(err); }
});

router.post('/staff/bookings/:id/checkout', requireStaff, async (req, res, next) => {
  const id = req.params.id;
  try {
    const bill = await loadBill(id);
    if (!bill) return res.redirect('/staff');
    if (bill.balance > 0) {
      flash(req, 'error', `Collect the balance of Rs ${bill.balance.toLocaleString('en-PK')} before checking out.`);
    } else if (await changeStay(id, 'checked_in', 'checked_out', 'available', req.session.staff.id)) {
      flash(req, 'ok', `${bill.booking.full_name} is checked out. Room ${bill.booking.room_number} is available again.`);
    } else {
      flash(req, 'error', 'Only a checked-in booking can be checked out.');
    }
    res.redirect(`/staff/bookings/${id}`);
  } catch (err) { next(err); }
});

// ---------- Rooms ----------
router.get('/staff/rooms', requireStaff, async (req, res, next) => {
  try {
    const [rooms] = await db.query(
      `SELECT r.room_id, r.room_number, r.status, rt.type_name, rt.price_per_night,
              (SELECT g.full_name FROM booking b JOIN guest g ON g.guest_id = b.guest_id
               WHERE b.room_id = r.room_id AND b.status = 'checked_in' LIMIT 1) AS current_guest
       FROM room r JOIN room_type rt ON rt.room_type_id = r.room_type_id
       ORDER BY r.room_number`);
    res.render('staff/rooms', { title: 'Rooms', rooms });
  } catch (err) { next(err); }
});

router.post('/staff/rooms/:id/status', requireStaff, async (req, res, next) => {
  const status = req.body.status;
  try {
    const [[room]] = await db.query('SELECT room_number FROM room WHERE room_id = ?', [req.params.id]);
    const [guest] = await db.query(
      "SELECT 1 FROM booking WHERE room_id = ? AND status = 'checked_in'", [req.params.id]);
    if (!room || !['available', 'maintenance'].includes(status)) {
      flash(req, 'error', 'Choose available or maintenance.');
    } else if (guest.length) {
      flash(req, 'error', `Room ${room.room_number} has a guest checked in. Its status changes at checkout.`);
    } else {
      await db.query('UPDATE room SET status = ? WHERE room_id = ?', [status, req.params.id]);
      flash(req, 'ok', `Room ${room.room_number} is now ${status}.`);
    }
    res.redirect('/staff/rooms');
  } catch (err) { next(err); }
});

// ---------- Reports ----------
router.get('/staff/reports', requireStaff, async (req, res, next) => {
  try {
    const [monthly] = await db.query('SELECT * FROM view_monthly_revenue ORDER BY month DESC');
    const [byType] = await db.query(
      `SELECT rt.type_name, COUNT(b.booking_id) AS bookings,
              SUM(DATEDIFF(b.checkout_date, b.checkin_date) * rt.price_per_night) AS revenue
       FROM booking b
       JOIN room r       ON r.room_id = b.room_id
       JOIN room_type rt ON rt.room_type_id = r.room_type_id
       WHERE b.status <> 'cancelled'
       GROUP BY rt.room_type_id, rt.type_name
       ORDER BY revenue DESC`);
    const [services] = await db.query(
      `SELECT sv.service_name, SUM(su.quantity) AS times_used, SUM(su.quantity * sv.price) AS income
       FROM service_usage su JOIN service sv ON sv.service_id = su.service_id
       GROUP BY sv.service_id, sv.service_name
       ORDER BY income DESC`);
    const [staffPerf] = await db.query(
      `SELECT s.full_name, d.dept_name, COUNT(b.booking_id) AS bookings
       FROM staff s
       JOIN department d   ON d.dept_id = s.department_id
       LEFT JOIN booking b ON b.staff_id = s.staff_id
       GROUP BY s.staff_id, s.full_name, d.dept_name
       ORDER BY bookings DESC, s.full_name`);
    const [methods] = await db.query(
      'SELECT method, COUNT(*) AS payments, SUM(amount) AS total FROM payment GROUP BY method ORDER BY total DESC');
    res.render('staff/reports', { title: 'Reports', monthly, byType, services, staffPerf, methods });
  } catch (err) { next(err); }
});

module.exports = router;
