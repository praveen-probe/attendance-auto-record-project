/**
 * Central configuration for all admin-configurable business rules.
 *
 * Why centralized here: the project report specifies these as
 * "Admin/Developer-Configurable (system-wide)" settings. For the pilot we
 * keep them as constants (matching the report's own recommendation to keep
 * v1 simple), but every function reads from this single module instead of
 * hardcoding numbers inline — so promoting this to a Firestore-backed
 * `config/system` document later is a one-file change, not a hunt across
 * the codebase.
 */

module.exports = {
  // Attendance finalization (Sprint 5 in the report)
  ENTRY_CUTOFF_MINUTES: 10, // must first connect within N minutes of period start
  CONNECTION_RATIO: 0.7, // must stay connected >= 70% of the period
  DISCONNECT_TOLERANCE_MINUTES: 7, // single continuous disconnect longer than this -> absent

  // Teacher no-show escalation (Sprint 7 in the report)
  ESCALATION_GRACE_MINUTES: 5, // grace window before first notification, and between each escalation step

  // Half-day computation (Sprint 8 in the report)
  MORNING_MAX_PERIOD_NO: 4, // periods 1-4 => morning block, 5+ => afternoon block
  HALF_DAY_MIN_PERIOD_RATIO: 0.5, // must attend >= 50% of periods in the block
  MORNING_REPORT_CRON: '50 12 * * *', // 12:50pm daily
  AFTERNOON_REPORT_CRON: '50 15 * * *', // 3:50pm daily

  TIMEZONE: 'Asia/Kolkata',

  // Firestore collection names — MUST match lib/core/services/firebase_service.dart exactly.
  COLLECTIONS: {
    USERS: 'users',
    ZONES: 'zones',
    SESSIONS: 'sessions',
    ATTENDANCE_LOGS: 'attendance_logs',
    OD_REQUESTS: 'od_requests',
    REPORTS: 'reports',
    ESCALATIONS: 'escalations', // new: persisted escalation cascade state, see escalation.js
  },
};
