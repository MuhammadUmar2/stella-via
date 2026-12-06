// One shared pool of MySQL connections for the whole app.
require('dotenv').config();
const mysql = require('mysql2/promise');

const host = process.env.DB_HOST || 'localhost';
const isLocal = ['localhost', '127.0.0.1', '::1'].includes(host);

const pool = mysql.createPool({
  host,
  // MySQL 8 sends its public key to check passwords. That is only safe to accept
  // when MySQL runs on this same computer, so it is allowed for local hosts only.
  allowPublicKeyRetrieval: isLocal,
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'stella_via',
  waitForConnections: true,
  connectionLimit: 10,
  dateStrings: true // return DATE columns as 'YYYY-MM-DD' text, no timezone shifts
});

module.exports = pool;
