const { onSchedule } = require('firebase-functions/v2/scheduler');
const { getFirestore } = require('firebase-admin/firestore');
const logger = require('firebase-functions/logger');
const {
  MORNING_MAX_PERIOD_NO,
  HALF_DAY_MIN_PERIOD_RATIO,
  MORNING_REPORT_CRON,
  AFTERNOON_REPORT_CRON,
  TIMEZONE,
  COLLECTIONS,
} = require('./config');

/**
 * WHY PERIOD NUMBER, NOT CLOCK TIME
 * ----------------------------------
 * The client-side AttendanceComputationService split morning/afternoon by
 * `session.startedAt.hour < 13`, which breaks the moment a teacher starts a
 * class a few minutes late/early across the boundary, or on a day with a
 * shifted timetable. The report's own schema already carries `periodNo` on
 * every zone, so blocks are computed from that instead: a period 4 class
 * that happens to start at 12:58 is still "morning" if periods 1-4 are
 * defined as the morning block (see config.MORNING_MAX_PERIOD_NO).
 */

exports.generateMorningHalfDayReport = onSchedule(
  { schedule: MORNING_REPORT_CRON, timeZone: TIMEZONE },
  async () => generateHalfDayReport('morning', (periodNo) => periodNo <= MORNING_MAX_PERIOD_NO),
);

exports.generateAfternoonHalfDayReport = onSchedule(
  { schedule: AFTERNOON_REPORT_CRON, timeZone: TIMEZONE },
  async () => generateHalfDayReport('afternoon', (periodNo) => periodNo > MORNING_MAX_PERIOD_NO),
);

async function generateHalfDayReport(block, periodMatchesBlock) {
  const db = getFirestore();
  const dateStr = new Date().toISOString().split('T')[0];

  const zonesSnap = await db.collection(COLLECTIONS.ZONES).get();
  const blockZones = zonesSnap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .filter((z) => periodMatchesBlock(z.periodNo));

  if (blockZones.length === 0) {
    logger.info(`generateHalfDayReport(${block}): no zones configured for this block, skipping`);
    return;
  }

  const sessionsSnap = await db
    .collection(COLLECTIONS.SESSIONS)
    .where('date', '==', dateStr)
    .get();
  const blockZoneIds = new Set(blockZones.map((z) => z.id));
  const blockSessions = sessionsSnap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .filter((s) => blockZoneIds.has(s.zoneId));

  // Every student who could have attended a period in this block today.
  const studentIds = new Set(blockZones.flatMap((z) => z.studentWhitelist || []));

  let presentCount = 0;
  let absentCount = 0;
  let odCount = 0;
  const perStudent = {};

  for (const studentId of studentIds) {
    const relevantSessions = blockSessions.filter((s) => {
      const zone = blockZones.find((z) => z.id === s.zoneId);
      return zone && (zone.studentWhitelist || []).includes(studentId);
    });

    if (relevantSessions.length === 0) {
      continue; // no classes for this student in the block (e.g. elective mismatch)
    }

    const logsSnap = await db
      .collection(COLLECTIONS.ATTENDANCE_LOGS)
      .where('studentId', '==', studentId)
      .get();
    const logsBySession = new Map(logsSnap.docs.map((d) => [d.data().sessionId, d.data()]));

    const attendedCount = relevantSessions.filter((s) => {
      const status = logsBySession.get(s.id)?.status;
      return status === 'present' || status === 'od';
    }).length;

    const ratio = attendedCount / relevantSessions.length;
    let status;
    if (ratio >= HALF_DAY_MIN_PERIOD_RATIO) {
      status = logsBySession.get(relevantSessions[0].id)?.status === 'od' ? 'od' : 'present';
    } else {
      status = 'absent';
    }

    perStudent[studentId] = { status, attendedCount, totalPeriods: relevantSessions.length };
    if (status === 'present') presentCount += 1;
    else if (status === 'od') odCount += 1;
    else absentCount += 1;
  }

  const reportId = `halfday_${dateStr}_${block}`;
  await db.collection(COLLECTIONS.REPORTS).doc(reportId).set({
    type: 'half_day',
    block,
    date: dateStr,
    generatedAt: new Date(),
    data: { presentCount, absentCount, odCount, perStudent },
  });

  logger.info(
    `generateHalfDayReport(${block}): ${dateStr} — present=${presentCount} absent=${absentCount} od=${odCount}`,
  );
}

module.exports.generateHalfDayReport = generateHalfDayReport;
