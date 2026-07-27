# TESTING.md — Sprint 9: Testing & Calibration

This turns the report's Section 10 checklist into concrete steps, split by
what can be verified now (unit/emulator) vs. what genuinely needs a physical
classroom pilot.

## A. Automatable now (Cloud Functions logic)

These run against the business-rule functions directly — no phone, no
classroom needed. Suggested tool: Firebase Emulator Suite
(`firebase emulators:start --only functions,firestore`) plus a small script
or the Functions Shell (`firebase functions:shell`) driving `computeFinalStatus`
from `attendanceFinalization.js` and `processEscalation` from `escalation.js`
directly, since both are exported as pure(ish) functions for this reason.

- [ ] `computeFinalStatus`: connects within cutoff, stays >=70% → `present`
- [ ] `computeFinalStatus`: connects after 10-min cutoff → `absent`, even if connected the rest of the period
- [ ] `computeFinalStatus`: connects on time but total connected time < 70% of period → `absent`
- [ ] `computeFinalStatus`: connects on time, plenty of total time, but one disconnect gap > 7 min → `absent`
- [ ] `computeFinalStatus`: never connects at all → `absent`
- [ ] `finalizeSessionAttendance`: approved OD for a student on this exact session → `od`, regardless of BLE data
- [ ] `processEscalation`: level 0 fires exactly at the 5-minute mark, not before
- [ ] `processEscalation`: same level is never notified twice (re-run the function twice for the same minute, confirm only 1 notification)
- [ ] `processEscalation`: backup teacher #1 notified after second grace window if assigned teacher hasn't started
- [ ] `processEscalation`: cascades correctly through backup #2, #3, etc.
- [ ] `processEscalation`: chain exhausted → session flagged "Uncovered" exactly once, all teachers in chain notified
- [ ] `processEscalation`: a session existing for the zone/date at any point stops all further escalation for that period
- [ ] `generateHalfDayReport`: student attending >=50% of block's periods → `present` for the block
- [ ] `generateHalfDayReport`: student attending <50% → `absent` for the block
- [ ] `generateHalfDayReport`: correctly excludes students with no classes in that block (no false absences)
- [ ] `onODRequestCreated`/`onODRequestDecided`: correct recipient resolution for period-specific vs. full-day requests
- [ ] Firestore rules (`firestore.rules`): student cannot write another student's `attendance_logs` doc; student cannot set `status` directly; only Admin SDK (Cloud Functions) can write `reports`

## B. Requires the app running (emulator or a real device, no classroom needed)

- [ ] Login → role-based routing → correct dashboard (student vs teacher)
- [ ] `/student/od-request` and `/student/history` are now reachable from the dashboard (were dead-end "coming soon" snackbars before this phase)
- [ ] `/teacher/od-approvals` reachable from teacher dashboard
- [ ] FCM token appears on `users/{uid}.fcmToken` in Firestore after login
- [ ] "Start Class" creates a `sessions` doc with `status: active`
- [ ] "End Class" flips `status` to `completed` — confirm `finalizeSessionAttendance` fires within a few seconds and attendance_logs get a real `status`

## C. Requires physical classroom testing (per report Section 9 — cannot be shortcut)

- [ ] Student only connects to their own Zone's session, even when an adjacent classroom's signal is in range (the report's whole reason for Zone filtering)
- [ ] BLE range/RSSI threshold tuned for your actual room size and wall material
- [ ] iOS: background scanning behavior confirmed (foreground-only for pilot, or iBeacon region monitoring configured)
- [ ] Android: app whitelisted in battery optimization on Xiaomi/Vivo/Oppo test devices — confirm scanning survives 30+ min in background
- [ ] Escalation grace period (currently 5 min) matches real class-to-class travel time in your building
- [ ] Full walkthrough of the report's original Section 10 checklist end-to-end with real students/teachers

## Known gap blocking a full pilot run

`PresenceTrackerService` (added this phase) is not yet wired into
`student_dashboard.dart`, so section B/C tests involving real BLE presence
data won't have anything to verify yet — this is flagged as the top
remaining item in `PROJECT_STATUS.md`.
