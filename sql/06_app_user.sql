-- =====================================================================
--  Stella Via  ·  06_app_user.sql
--  Creates the MySQL account the web app uses, so the app never logs in
--  as root. Run once in Workbench while connected as root.
--  Change the password, then put the same password in app/.env
-- =====================================================================

CREATE USER IF NOT EXISTS 'stella_app'@'localhost' IDENTIFIED BY 'change-me';

-- The app may read and change rows, but cannot drop or alter tables
GRANT SELECT, INSERT, UPDATE, DELETE ON stella_via.* TO 'stella_app'@'localhost';
