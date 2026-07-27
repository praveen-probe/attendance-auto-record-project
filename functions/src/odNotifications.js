const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const logger = require('firebase-functions/logger');
const { notifyUser } = require('./notify');
const { COLLECTIONS } = require('./config');

/**
 * On create: tell the relevant teacher a new OD request is waiting.
 * For a period-specific request we resolve the teacher via the session's
 * zone. For a full-day request there's no single session to key off, so we
 * notify every teacher who has a zone containing this student (their
 * regular teachers for the day) — simplest correct behavior for the pilot;
 * a dedicated "class advisor" role is a v1+ concept per the report.
 */
exports.onODRequestCreated = onDocumentCreated(
  `${COLLECTIONS.OD_REQUESTS}/{requestId}`,
  async (event) => {
    const db = event.data.ref.firestore;
    const messaging = require('firebase-admin/messaging').getMessaging();
    const request = event.data.data();

    const teacherIds = new Set();

    if (request.sessionId) {
      const sessionSnap = await db.collection(COLLECTIONS.SESSIONS).doc(request.sessionId).get();
      if (sessionSnap.exists) {
        const zoneSnap = await db.collection(COLLECTIONS.ZONES).doc(sessionSnap.data().zoneId).get();
        if (zoneSnap.exists) teacherIds.add(zoneSnap.data().assignedTeacherId);
      }
    } else {
      const zonesSnap = await db
        .collection(COLLECTIONS.ZONES)
        .where('studentWhitelist', 'array-contains', request.studentId)
        .get();
      zonesSnap.docs.forEach((d) => teacherIds.add(d.data().assignedTeacherId));
    }

    for (const teacherId of teacherIds) {
      await notifyUser(
        db,
        messaging,
        teacherId,
        { title: 'New OD Request', body: `A student submitted an OD request: ${request.reason}` },
        { requestId: event.params.requestId, type: 'od_request' },
      );
    }
    logger.info(`onODRequestCreated: notified ${teacherIds.size} teacher(s) for request ${event.params.requestId}`);
  },
);

/**
 * On update: tell the student once a teacher approves or rejects.
 */
exports.onODRequestDecided = onDocumentUpdated(
  `${COLLECTIONS.OD_REQUESTS}/{requestId}`,
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (before.status === after.status) return;
    if (after.status !== 'approved' && after.status !== 'rejected') return;

    const db = event.data.after.ref.firestore;
    const messaging = require('firebase-admin/messaging').getMessaging();

    await notifyUser(
      db,
      messaging,
      after.studentId,
      {
        title: `OD Request ${after.status === 'approved' ? 'Approved' : 'Rejected'}`,
        body: `Your OD request has been ${after.status}.`,
      },
      { requestId: event.params.requestId, type: 'od_decision' },
    );
  },
);
