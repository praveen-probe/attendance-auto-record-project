const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const logger = require('firebase-functions/logger');
const {
  ENTRY_CUTOFF_MINUTES,
  CONNECTION_RATIO,
  DISCONNECT_TOLERANCE_MINUTES,
  COLLECTIONS,
} = require('./config');

/**
 * WHY THIS FUNCTION EXISTS
 * ------------------------
 * Previously, `session_screen.dart`'s `_finalizeAttendance()` computed
 * present/absent entirely on the teacher's phone using fabricated
 * placeholder values (it always fed `requiredConnectionMinutes` back into
 * itself as `totalConnectedMinutes`, so every student was marked present
 * regardless of real BLE presence). That also meant finalization silently
 * never happened if the teacher's app crashed or was force-closed before
 * "End Class" was tapped.
 *
 * This Cloud Function is now the single source of truth. It fires whenever
 * a session document flips to status "completed" (whether the teacher
 * tapped "End Class" normally, or a scheduled cleanup job — future work —
 * force-closes a stale session) and reads the *real* presence data written
 * by the student app during the live session (see PresenceTrackerService on
 * the client, which now updates attendance_logs/{sessionId}_{studentId} in
 * real time). The client no longer computes final status at all; it only
 * flips the session to "completed".
 */
exports.finalizeSessionAttendance = onDocumentUpdated(
  `${COLLECTIONS.SESSIONS}/{sessionId}`,
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    const { sessionId } = event.params;

    if (before.status === after.status || after.status !== 'completed') {
      return; // only act on the not-completed -> completed transition
    }

    const db = event.data.after.ref.firestore;

    const zoneSnap = await db.collection(COLLECTIONS.ZONES).doc(after.zoneId).get();
    if (!zoneSnap.exists) {
      logger.error(`finalizeSessionAttendance: zone ${after.zoneId} not found for session ${sessionId}`);
      return;
    }
    const zone = zoneSnap.data();

    const sessionStart = after.startedAt.toDate();
    const sessionEnd = (after.endedAt ? after.endedAt.toDate() : new Date());
    const sessionDurationMinutes = Math.max(1, (sessionEnd - sessionStart) / 60000);
    const requiredConnectedMinutes = sessionDurationMinutes * CONNECTION_RATIO;

    // Approved ODs for this exact session override BLE presence entirely.
    const odSnap = await db
      .collection(COLLECTIONS.OD_REQUESTS)
      .where('sessionId', '==', sessionId)
      .where('status', '==', 'approved')
      .get();
    const odStudentIds = new Set(odSnap.docs.map((d) => d.data().studentId));

    const batch = db.batch();
    let presentCount = 0;
    let absentCount = 0;
    let odCount = 0;

    for (const studentId of zone.studentWhitelist) {
      const logRef = db.collection(COLLECTIONS.ATTENDANCE_LOGS).doc(`${sessionId}_${studentId}`);

      if (odStudentIds.has(studentId)) {
        batch.set(logRef, { sessionId, studentId, status: 'od' }, { merge: true });
        odCount += 1;
        continue;
      }

      const logSnap = await logRef.get();

      if (logSnap.exists) {
        const data = logSnap.data();
        if (data.isOverridden === true) {
          const status = data.status || 'present';
          batch.set(logRef, { status }, { merge: true });
          if (status === 'present') presentCount += 1;
          else absentCount += 1;
          continue;
        }
      }

      if (!logSnap.exists) {
        // Never connected at all during the period.
        batch.set(logRef, {
          sessionId,
          studentId,
          status: 'absent',
          firstConnectedAt: null,
          lastSeenAt: null,
          totalConnectedMinutes: 0,
        }, { merge: true });
        absentCount += 1;
        continue;
      }

      const data = logSnap.data();
      const status = computeFinalStatus({
        firstConnectedAt: data.firstConnectedAt ? data.firstConnectedAt.toDate() : null,
        totalConnectedMinutes: data.totalConnectedMinutes || 0,
        longestDisconnectMinutes: data.longestDisconnectMinutes || 0,
        sessionStart,
        requiredConnectedMinutes,
      });

      batch.set(logRef, { status }, { merge: true });
      if (status === 'present') presentCount += 1;
      else absentCount += 1;
    }

    batch.set(
      db.collection(COLLECTIONS.SESSIONS).doc(sessionId),
      { finalizedAt: new Date(), presentCount, absentCount, odCount },
      { merge: true },
    );

    await batch.commit();
    logger.info(
      `finalizeSessionAttendance: session ${sessionId} finalized — present=${presentCount} absent=${absentCount} od=${odCount}`,
    );
  },
);

/**
 * Pure function (no I/O) so it's trivially unit-testable — mirrors the
 * three business rules from the report section 9/10:
 *  1. must first connect within ENTRY_CUTOFF_MINUTES of period start
 *  2. must stay connected for >= CONNECTION_RATIO of the period
 *  3. a single continuous disconnect longer than DISCONNECT_TOLERANCE_MINUTES
 *     fails the student regardless of total connected time
 */
function computeFinalStatus({
  firstConnectedAt,
  totalConnectedMinutes,
  longestDisconnectMinutes,
  sessionStart,
  requiredConnectedMinutes,
}) {
  if (!firstConnectedAt) return 'absent';

  const minutesToFirstConnect = (firstConnectedAt - sessionStart) / 60000;
  if (minutesToFirstConnect > ENTRY_CUTOFF_MINUTES) return 'absent';

  if (longestDisconnectMinutes > DISCONNECT_TOLERANCE_MINUTES) return 'absent';

  if (totalConnectedMinutes < requiredConnectedMinutes) return 'absent';

  return 'present';
}

module.exports.computeFinalStatus = computeFinalStatus;
