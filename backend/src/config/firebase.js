import { initializeApp, cert, getApps } from 'firebase-admin/app';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { config } from './env.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

let firebaseApp = null;

export function getFirebaseApp() {
  if (firebaseApp) return firebaseApp;

  const serviceAccountPath = path.resolve(
    __dirname,
    '../../',
    config.firebase.serviceAccountPath
  );

  if (!fs.existsSync(serviceAccountPath)) {
    throw new Error(`No existe: ${serviceAccountPath}`);
  }

  const serviceAccount = JSON.parse(
    fs.readFileSync(serviceAccountPath, 'utf8')
  );

  if (getApps().length === 0) {
    firebaseApp = initializeApp({
      credential: cert(serviceAccount),
    });
  } else {
    firebaseApp = getApps()[0];
  }

  console.log('[firebase] Firebase Admin inicializado correctamente.');
  return firebaseApp;
}