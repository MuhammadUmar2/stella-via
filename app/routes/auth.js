// Guest sign up, log in and log out.
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const router = express.Router();

// ---------- Sign up ----------
router.get('/signup', (req, res) => {
  res.render('signup', { title: 'Create an account', error: null, form: {} });
});

router.post('/signup', async (req, res, next) => {
  const form = {
    full_name: (req.body.full_name || '').trim(),
    phone: (req.body.phone || '').trim(),
    email: (req.body.email || '').trim().toLowerCase(),
    cnic: (req.body.cnic || '').trim()
  };
  const password = req.body.password || '';
  const show = (error) => res.status(400).render('signup', { title: 'Create an account', error, form });

  if (!form.full_name || !form.phone || !form.email) return show('Name, phone and email are required.');
  if (!/^03\d{9}$/.test(form.phone)) return show('Phone must be 11 digits and start with 03, for example 03001234567.');
  if (!/^\S+@\S+\.\S+$/.test(form.email)) return show('Enter a valid email address.');
  if (form.cnic && !/^\d{5}-\d{7}-\d$/.test(form.cnic)) return show('CNIC must look like 42101-1234567-1, or leave it empty.');
  if (password.length < 6) return show('Password must be at least 6 characters.');

  try {
    const hash = await bcrypt.hash(password, 10);
    const [result] = await db.query(
      'INSERT INTO guest (full_name, phone, email, cnic, password_hash) VALUES (?, ?, ?, ?, ?)',
      [form.full_name, form.phone, form.email, form.cnic || null, hash]
    );
    req.session.regenerate((err) => {
      if (err) return next(err);
      req.session.guest = { id: result.insertId, name: form.full_name };
      res.redirect('/my-bookings');
    });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      // The UNIQUE constraints on guest catch duplicates for us
      const field = /email/.test(err.message) ? 'email' : /phone/.test(err.message) ? 'phone number' : 'CNIC';
      return show(`An account with this ${field} already exists. Log in instead.`);
    }
    next(err);
  }
});

// ---------- Log in ----------
router.get('/login', (req, res) => {
  res.render('login', { title: 'Log in', error: null, email: '' });
});

router.post('/login', async (req, res, next) => {
  const email = (req.body.email || '').trim().toLowerCase();
  const password = req.body.password || '';
  try {
    const [rows] = await db.query(
      'SELECT guest_id, full_name, password_hash FROM guest WHERE email = ?',
      [email]
    );
    const guest = rows[0];
    const ok = guest && guest.password_hash.startsWith('$2') && await bcrypt.compare(password, guest.password_hash);
    if (!ok) {
      return res.status(401).render('login', { title: 'Log in', error: 'Email or password is incorrect.', email });
    }
    req.session.regenerate((err) => {
      if (err) return next(err);
      req.session.guest = { id: guest.guest_id, name: guest.full_name };
      res.redirect('/my-bookings');
    });
  } catch (err) {
    next(err);
  }
});

// ---------- Log out ----------
router.post('/logout', (req, res) => {
  req.session.destroy(() => res.redirect('/'));
});

module.exports = router;
