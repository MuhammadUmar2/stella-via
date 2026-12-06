// Gives every sample guest the password "stella123" so you can log in as them.
// The sample data only has placeholder hashes, which can never match a password.
// Run once with:  npm run demo-passwords
const bcrypt = require('bcryptjs');
const db = require('../db');

(async () => {
  try {
    const hash = await bcrypt.hash('stella123', 10);
    const [result] = await db.query(
      "UPDATE guest SET password_hash = ? WHERE password_hash LIKE 'placeholder_hash_%'",
      [hash]
    );
    console.log(`${result.affectedRows} sample guests can now log in with the password: stella123`);
    console.log('Example: ali.hassan@example.com / stella123');
  } catch (err) {
    console.error('Could not update passwords:', err.message);
  } finally {
    await db.end();
  }
})();
