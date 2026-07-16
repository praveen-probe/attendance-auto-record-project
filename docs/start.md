project discription

Automatic Proximity-Based Attendance App — Complete Project Report
1. Project Description
The Automatic Proximity-Based Attendance App is a single mobile application that replaces manual, notebook-based classroom attendance with automatic detection using Bluetooth Low Energy (BLE). When a teacher starts a class session, their phone broadcasts a signal unique to that exact timetable slot; students' phones detect it automatically in the background and are marked present if they remain in range for the required duration. If a student leaves range or never connects, they're marked absent — eliminating manual roll calls and proxy attendance for absent friends.
Each classroom's timetable slot is treated as a Zone — a defined package of section, assigned teacher, and whitelisted student list for that period — so that even in colleges where classrooms sit right next to each other, a student's app only ever responds to their own class's signal, never a neighboring one. The system also actively monitors teacher punctuality: if a teacher doesn't start class within 5 minutes of the scheduled time, the app automatically escalates a notification through a backup chain of teachers so the period doesn't go uncovered. For genuine exceptions like medical emergencies or college events, teachers can grant OD (On Duty) approval so a student is marked present without needing to be physically in range.
One app serves everyone — students and teachers log into the same application, and the dashboard shown adapts automatically based on their role.

2. Core Features
For Students

Auto-detection — no manual check-in, presence logged automatically when in classroom range
Live connection status (green/red indicator dot) showing real-time presence
Zone-filtered detection — app only responds to the specific teacher/session matching their own timetable, ignoring signals from adjacent classrooms
OD request (period-specific or full-day) with reason + description, sent directly to the relevant teacher
Attendance history — calendar view, color-coded by status (present / absent / OD)
Subject-wise and overall attendance percentage tracker

For Teachers

One-tap "Start Class" / "End Class" per period, tied to their timetable
Live roster — real-time present/absent count and per-student status
Manual override — mark a student present if their BLE connection fails
OD approvals — one-tap approve/reject student requests
Auto-generated period reports, viewable report history
Absence escalation alerts — notified if assigned to a period and hasn't started class within 5 minutes

System-Level

Zone-based timetable whitelisting — every classroom period is a defined Zone (section + teacher + student list) preventing cross-classroom signal interference
Teacher no-show escalation — if a teacher doesn't respond within the grace window, a notification cascades to backup teachers one by one until someone accepts or the period is flagged uncovered
Automatic half-day computation (morning/afternoon blocks) derived from period-level data
Scheduled report generation at fixed times daily
Push notifications for OD approvals, disconnect warnings, and escalation alerts
Admin/developer-editable timetable and Zone configuration — no hardcoding, changes reflect immediately


3. Settings & Configurable Options
Student Settings

Notification preferences (OD status updates, disconnect warnings)
Linked device management (device ID tied to their account for attendance detection)
Profile info (name, roll number, section, department)

Teacher Settings

Assigned subjects/sections/Zones (view-only for teacher, editable by admin)
Notification preferences (new OD requests, escalation alerts, low-attendance flags)
Report format/viewing preferences

Admin/Developer-Configurable (system-wide)

Class start time & late-entry cutoff (e.g., 9:10am start, 9:20am cutoff)
Minimum connection duration to count as present (e.g., 70% of period)
Continuous disconnect tolerance before marking absent (e.g., 7 minutes)
Half-day block boundaries (which periods count as morning/afternoon)
Report generation schedule (fixed daily trigger times)
BLE range/signal strength threshold (tuned per classroom size)
Zone editor — create/edit/reassign section, teacher, and student whitelist per timetable slot
Escalation chain editor — define backup teacher order per subject/department, and grace-period timing before escalation fires


4. Technology Stack
LayerTechnologyPurposeApp frameworkFlutter (Dart)Single codebase, one app for Android + iOSBLE broadcast (teacher)flutter_ble_peripheralTeacher's phone advertises session signalBLE scan (student)flutter_blue_plusStudent's phone detects and filters signalsAuthFirebase AuthenticationLogin for both roles, free tierDatabaseCloud FirestoreReal-time data storage and syncBackend logicFirebase Cloud Functions (Node.js)Attendance finalization, escalation logic, scheduled reportsPush notificationsFirebase Cloud MessagingOD alerts, escalation alerts, disconnect warningsState managementRiverpod (or Provider)App-side data flowHostingFully on FirebaseZero cost at pilot scaleDistribution (pilot)Sideloaded APKNo Play Store needed for classroom pilot

5. Zone-Based Connection Logic (New Addition — Adjacent Classroom Fix)
Problem solved: BLE signals can leak beyond one classroom into neighboring rooms. Filtering by signal strength alone isn't reliable enough in tightly packed college buildings.
Solution: Filtering happens at the software/session level, not by physically containing the signal.

Every class period is defined as a Zone: {zoneId, section, assignedTeacherId, studentWhitelist[], periodNo, timetableSlot}
When a teacher starts class, the broadcast carries a session ID built from their Zone's data
The student app cross-checks: "Does this signal's session ID match MY section's Zone for the CURRENT period on the timetable?"
Any signal not matching the student's own Zone is ignored — even if physically detectable from an adjacent room
Zones are fully editable by admin/developer — reassigning a teacher, changing a section's room, or updating the student list takes effect immediately without needing code changes

javascript// Simplified matching logic (Cloud Function / client-side check)
function isValidSession(scannedSessionId, student) {
  const currentZone = getZoneForStudent(student.section, getCurrentPeriod());
  return scannedSessionId === currentZone.expectedSessionId;
}

6. Teacher No-Show Escalation Logic (New Addition)
Trigger: Period start time reached, but "Start Class" not tapped within 5 minutes.
Flow:

Cloud Function checks Zone's assigned teacher — if session not started, sends push notification: "Your [Subject] class for [Section] has started — please begin."
If no response within a defined grace window (e.g., another 5 minutes) → escalation moves to Backup Teacher #1 for that subject
If Backup #1 doesn't respond → cascades to Backup #2, and so on down a pre-defined list
If the entire chain is exhausted with no response → flags the period as "Uncovered" and notifies the Class Advisor/HOD dashboard (v1+ feature)

Configuration note: For the pilot, use a fixed backup list per subject/department (set once by admin) rather than dynamically checking every teacher's live availability — simpler to build correctly, and sufficient at classroom-pilot scale. Dynamic "any free teacher" matching can be a v1+ upgrade once the core system is proven.
javascriptfunction checkTeacherNoShow(zoneId) {
  const zone = getZone(zoneId);
  if (!zone.sessionStarted && minutesSincePeriodStart(zone) >= 5) {
    notifyTeacher(zone.assignedTeacherId);
    scheduleEscalationCheck(zoneId, delayMinutes: 5);
  }
}

function escalate(zoneId, backupIndex) {
  const backupList = getBackupTeachers(zoneId.subject);
  if (backupIndex >= backupList.length) {
    flagPeriodUncovered(zoneId);
    return;
  }
  notifyTeacher(backupList[backupIndex]);
  scheduleEscalationCheck(zoneId, delayMinutes: 5, nextIndex: backupIndex + 1);
}

7. Updated Firestore Data Schema
zones/{zoneId}
  - section: string
  - assignedTeacherId: string
  - periodNo: number
  - dayOfWeek: string
  - startTime, endTime: string
  - studentWhitelist: [studentId, ...]
  - backupTeacherOrder: [teacherId, teacherId, ...]

users/{userId}
  - name, role: "student" | "teacher"
  - rollNo / employeeId, department, section, deviceId

sessions/{sessionId}
  - zoneId: string
  - date: string
  - status: "not_started" | "active" | "completed" | "escalated" | "uncovered"
  - startedAt, endedAt

attendanceLogs/{sessionId}/students/{studentId}
  - status: "present" | "absent" | "od" | "manual"
  - firstConnectedAt, lastSeenAt, totalConnectedMinutes

odRequests/{requestId}
  - studentId, type: "period" | "full_day", sessionId (nullable)
  - reason, description, status, approvedBy, timestamp

reports/{reportId}
  - type: "period" | "half_day"
  - sessionId or date+block
  - generatedAt, data: { presentCount, absentCount, odCount }

8. Complete Development Workflow
Sprint 1 — Foundation
Firebase setup (Auth + Firestore), shared login screen, role-based routing to Student/Teacher dashboards.
Sprint 2 — Zone System
Build the Zone data model and admin-editable Zone configuration (section, teacher, student whitelist, backup chain per timetable slot).
Sprint 3 — BLE Core with Zone Filtering
Teacher broadcast tied to Zone session ID; student scan cross-checks against their own Zone before logging connection. Green/red status dot.
Sprint 4 — Live Teacher Dashboard
Real-time roster, present/absent counter, manual override toggle.
Sprint 5 — Attendance Finalization Logic
Cloud Function for period-end present/absent computation (10-min entry cutoff, 70% connection ratio, 7-min disconnect tolerance).
Sprint 6 — OD Workflow
Student request screen, teacher approval tab, push notifications on approval/rejection.
Sprint 7 — Teacher No-Show Escalation
Cloud Function monitoring session start times, notification cascade through backup teacher list, "Uncovered" flag if chain exhausted.
Sprint 8 — Half-Day Logic + Reports
Scheduled Cloud Functions (12:50pm/3:50pm), in-app report and history screens.
Sprint 9 — Testing & Calibration
Real classroom BLE range testing (critical for Zone filtering accuracy), edge case handling, escalation timing tuning.
Sprint 10 — Pilot Launch
Build APK, sideload to classroom devices, run live pilot.

9. Critical Calibration Notes

BLE range/RSSI threshold must be tested in your actual classroom before finalizing Zone-matching logic — signal leakage varies by wall material, room size, and phone models
iOS background BLE scanning is restricted — for pilot, keep the app foregrounded on iOS devices, or implement iBeacon region monitoring (Apple permits this specifically in background)
Android battery optimization (Xiaomi/Vivo/Oppo especially) can silently kill background BLE scanning — pilot users must whitelist the app in battery settings
Escalation grace periods should be tuned based on real class-to-class travel time in your building, not assumed


10. Testing Checklist Before Pilot Launch

 Student only connects to their own Zone's session, even when adjacent classroom signals are in range
 Student in range within 10-min cutoff → shows Present
 Student leaves range >7 continuous minutes → flips to Absent
 OD request → teacher approval → status correctly becomes "OD"
 Manual override works when BLE fails for a student
 Teacher no-show at 5 min triggers notification correctly
 Escalation cascades to backup teacher if primary doesn't respond
 "End Class" correctly finalizes and locks period attendance
 Half-day report computes correctly per block rules
 Zone/timetable changes made by admin reflect immediately in app behavior


11. Cost
₹0 for pilot — Firebase free tier (Auth, Firestore, Cloud Functions, Cloud Messaging) fully covers classroom-scale usage. No Play Store publishing required at this stage.