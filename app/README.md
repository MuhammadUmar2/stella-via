# Stella Via web app

Node.js + Express + MySQL. Pages: room list with a date search, guest sign up and log in, and "My bookings" with the bill for each stay.

## First-time setup

1. In MySQL Workbench, run `sql/01_schema.sql`, `sql/02_sample_data.sql`, `sql/03_views.sql`, then `sql/06_app_user.sql` (change its password first).
2. In this `app` folder, copy `.env.example` to a new file called `.env` and put the same password in `DB_PASSWORD`.
3. Open a terminal in this folder and run:
   ```
   npm install
   npm run demo-passwords
   npm run dev
   ```
4. Open http://localhost:3000

`npm run demo-passwords` lets the sample guests log in, for example `ali.hassan@example.com` with password `stella123`.

## Files

| File | What it does |
|---|---|
| `server.js` | Starts the server and checks the database connection |
| `db.js` | MySQL connection pool, settings from `.env` |
| `routes/rooms.js` | Home page: all rooms, or rooms free between two dates |
| `routes/auth.js` | Sign up, log in, log out (passwords hashed with bcrypt) |
| `routes/bookings.js` | My bookings and the bill for each one |
| `views/*.ejs` | The HTML pages |
| `public/css/style.css` | Styling |
