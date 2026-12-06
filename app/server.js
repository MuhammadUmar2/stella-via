// Stella Via: web server entry point.  Run with:  npm run dev
require('dotenv').config();
const path = require('path');
const express = require('express');
const session = require('express-session');
const db = require('./db');

const app = express();

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));

// Small helpers every page can use
app.locals.money = (n) => 'Rs ' + Number(n).toLocaleString('en-PK', { maximumFractionDigits: 0 });
app.locals.fmtDate = (s) => new Date(s + 'T00:00:00').toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
app.locals.statusLabel = (s) => s.replace('_', ' ').replace(/^\w/, (c) => c.toUpperCase());

app.use(express.urlencoded({ extended: false }));
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret: process.env.SESSION_SECRET || 'dev-only-secret',
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, maxAge: 1000 * 60 * 60 * 4 } // 4 hours
}));

// Make the logged-in guest (if any) available to every page
app.use((req, res, next) => {
  res.locals.guest = req.session.guest || null;
  res.locals.staff = req.session.staff || null;
  res.locals.path = req.path;
  res.locals.flash = req.session.flash || null; // one-time message after a form
  delete req.session.flash;
  next();
});

app.use('/', require('./routes/rooms'));
app.use('/', require('./routes/auth'));
app.use('/', require('./routes/bookings'));
app.use('/', require('./routes/staff'));

app.use((req, res) => {
  res.status(404).render('error', { title: 'Page not found', message: 'That page does not exist.' });
});

app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).render('error', { title: 'Something went wrong', message: 'The server hit an error. Check the terminal for details.' });
});

const PORT = Number(process.env.PORT) || 3000;

// Check the database first, so a wrong password shows a clear message
db.query('SELECT COUNT(*) AS n FROM room')
  .then(([rows]) => {
    app.listen(PORT, () => {
      console.log(`Connected to MySQL: ${rows[0].n} rooms found.`);
      console.log(`Stella Via is running at http://localhost:${PORT}`);
    });
  })
  .catch((err) => {
    console.error('Could not connect to MySQL:', err.message);
    console.error('Check DB_USER, DB_PASSWORD and DB_NAME in your .env file, and that MySQL is running.');
    process.exit(1);
  });
