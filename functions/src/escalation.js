const { onSchedule } = require('firebase-functions/v2/scheduler');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const logger = require('firebase-functions/logger');
const { notifyUser } = require('./notify');
const { ESCALATION_GRACE_MINUTES, TIMEZONE, COLLECTIONS } = require('./config');

const DAY_NAMES = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

/**
 * WHY THIS RUNS SERVER-SIDE ON A SCHEDULE
 * ----------------------------------------
 * The client-side `EscalationService.checkForNoShowEscalations()` only ever
 * runs while *someone's* app happens to be open and calling it — there's no
 * guarantee it fires reliably, and nothing prevents it from re-sending the
 * same notification every time it's called. This function replaces it as
 * the authoritative cascade: it runs every minute regardless of whether any
 * app is open, and tracks progress in `escalations/{zoneId}_{date}` so each
 * escalation level is only ever notified once.
 *
 * The client-side EscalationService can stay as-is for now — it's harmless
 * (it just logs) — but its FCM-sending TODO should not be implemented, to
 * avoid duplicate notifications firing from two places.
 */
exports.checkTeacherNoShow = onSchedule(
  { schedule: 'every 1 minutes', timeZone: TIMEZONE },
  async () => {
    const db = getFirestore();
    const messaging = getMessaging();

    const now = new Date();
    const todayName = DAY_NAMES[now.getDay()];
    const dateStr = now.toISOString().split('T')[0];
    const nowMinutes = now.getHours() * 60 + now.getMinutes();

    const zonesSnap = await db
      .collection(COLLECTIONS.ZONES)
      .where('dayOfWeek', '==', todayName)
      .get();

    for (const zoneDoc of zonesSnap.docs) {
      const zone = zoneDoc.data();
      const startMinutes = parseTimeToMinutes(zone.startTime);
      const minutesSinceStart = nowMinutes - startMinutes;

      if (minutesSinceStart < ESCALATION_GRACE_MINUTES) continue; // period hasn't reached the grace window yet
      if (minutesSinceStart > 180) continue; // stale/misconfigured zone guard, don't loop forever on old data

      // If a session already exists for this zone today, the teacher (or a
      // backup) started class — nothing to escalate.
      const sessionSnap = await db
        .collection(COLLECTIONS.SESSIONS)
        .where('zoneId', '==', zoneDoc.id)
        .where('date', '==', dateStr)
        .limit(1)
        .get();
      if (!sessionSnap.empty) continue;

      await processEscalation({ db, messaging, zoneId: zoneDoc.id, zone, dateStr, minutesSinceStart });
    }
  },
);

async function processEscalation({ db, messaging, zoneId, zone, dateStr, minutesSinceStart }) {
  const stateRef = db.collection(COLLECTIONS.ESCALATIONS).doc(`${zoneId}_${dateStr}`);
  const stateSnap = await stateRef.get();
  const state = stateSnap.exists ? stateSnap.data() : { lastNotifiedLevel: -1, uncovered: false };

  if (state.uncovered) return; // chain already exhausted and flagged, nothing more to do today

  // Level 0 = assigned teacher, levels 1..N = backupTeacherOrder[0..N-1]
  const currentLevel = Math.floor(minutesSinceStart / ESCALATION_GRACE_MINUTES);
  if (currentLevel <= state.lastNotifiedLevel) return; // already handled this level

  const backupList = zone.backupTeacherOrder || [];

  if (currentLevel > backupList.length) {
    await stateRef.set(
      { lastNotifiedLevel: currentLevel, uncovered: true, uncoveredAt: new Date() },
      { merge: true },
    );
    logger.warn(`Zone ${zoneId} on ${dateStr} flagged UNCOVERED — escalation chain exhausted`);
    // Notify every configured backup teacher (and the assigned teacher) that the period went uncovered.
    for (const teacherId of [zone.assignedTeacherId, ...backupList]) {
      await notifyUser(
        db,
        messaging,
        teacherId,
        {
          title: 'Period Uncovered',
          body: `${zone.section} - Period ${zone.periodNo} has no teacher and is now flagged uncovered.`,
        },
        { zoneId, type: 'uncovered' },
      );
    }
    return;
  }

  const teacherId = currentLevel === 0 ? zone.assignedTeacherId : backupList[currentLevel - 1];
  const notificationType = currentLevel === 0 ? 'assigned' : `backup_${currentLevel - 1}`;

  await notifyUser(
    db,
    messaging,
    teacherId,
    {
      title: currentLevel === 0 ? 'Class Not Started' : 'Backup Teacher Needed',
      body: `${zone.section} - Period ${zone.periodNo} has not started. Please begin the class.`,
    },
    { zoneId, type: notificationType },
  );

  await stateRef.set({ lastNotifiedLevel: currentLevel, uncovered: false }, { merge: true });
  logger.info(`Zone ${zoneId}: escalation level ${currentLevel} -> notified ${teacherId} (${notificationType})`);
}

function parseTimeToMinutes(timeString) {
  const [hours, minutes] = timeString.split(':').map(Number);
  return hours * 60 + minutes;
}

module.exports.processEscalation = processEscalation;
