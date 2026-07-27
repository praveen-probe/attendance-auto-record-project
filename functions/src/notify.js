const logger = require('firebase-functions/logger');
const { COLLECTIONS } = require('./config');

/**
 * Single reusable notification path so every trigger (escalation, OD,
 * reports) sends pushes the same way instead of duplicating FCM logic.
 * Reads the recipient's token from users/{userId}.fcmToken, written by the
 * client in NotificationService (see lib/core/services/notification_service.dart).
 */
async function notifyUser(db, messaging, userId, { title, body }, data = {}) {
  if (!userId) return;

  const userSnap = await db.collection(COLLECTIONS.USERS).doc(userId).get();
  const token = userSnap.exists ? userSnap.data().fcmToken : null;

  if (!token) {
    logger.warn(`notifyUser: no fcmToken on file for user ${userId}, skipping push`);
    return;
  }

  try {
    await messaging.send({
      token,
      notification: { title, body },
      data: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, String(v)])),
    });
  } catch (err) {
    // A stale/uninstalled token is expected over time; log and move on rather
    // than letting one bad token fail an entire escalation/report run.
    logger.error(`notifyUser: failed to send to ${userId}`, err);
  }
}

module.exports = { notifyUser };
