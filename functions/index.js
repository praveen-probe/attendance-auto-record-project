const { initializeApp } = require('firebase-admin/app');

initializeApp();

// Sprint 5 — attendance finalization (real presence data, replaces client placeholder logic)
const { finalizeSessionAttendance } = require('./src/attendanceFinalization');
exports.finalizeSessionAttendance = finalizeSessionAttendance;

// Sprint 7 — teacher no-show escalation cascade
const { checkTeacherNoShow } = require('./src/escalation');
exports.checkTeacherNoShow = checkTeacherNoShow;

// Sprint 8 — scheduled half-day report generation
const { generateMorningHalfDayReport, generateAfternoonHalfDayReport } = require('./src/reports');
exports.generateMorningHalfDayReport = generateMorningHalfDayReport;
exports.generateAfternoonHalfDayReport = generateAfternoonHalfDayReport;

// Sprint 6 — OD request notifications
const { onODRequestCreated, onODRequestDecided } = require('./src/odNotifications');
exports.onODRequestCreated = onODRequestCreated;
exports.onODRequestDecided = onODRequestDecided;
