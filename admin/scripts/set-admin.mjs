// Gives (or with --remove takes away) read-only support access.
//
//   cd admin/scripts && npm install
//   GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json \
//     node set-admin.mjs someone@gmail.com [--remove]
//
// The service-account key comes from Firebase console → Project settings →
// Service accounts → Generate new private key. Never commit it.
// The person must have signed in to the panel once, then sign out and in
// again after this runs.
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const [email, flag] = process.argv.slice(2);
if (!email) {
  console.error('Usage: node set-admin.mjs <email> [--remove]');
  process.exit(1);
}

initializeApp({ credential: applicationDefault(), projectId: 'itstime-a5a7a' });
const auth = getAuth();
const user = await auth.getUserByEmail(email);
const admin = flag !== '--remove';
await auth.setCustomUserClaims(user.uid, { ...(user.customClaims ?? {}), admin });
console.log(`${email}: admin = ${admin}`);
