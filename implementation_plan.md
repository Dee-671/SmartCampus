# Live Geofencing Attendance System Implementation Plan

This plan outlines the steps to build a real-time, location-based attendance system using geofencing. Students will only be able to mark attendance if they are within a specified radius of the teacher's live location.

## User Review Required

> [!IMPORTANT]
> The existing `attendance` table exists. To avoid breaking old code, I will create new tables `live_sessions` and `live_attendance`. I will also add a `class_id` column to the `students` table to support the class-based filtering requested.

> [!WARNING]
> This feature requires high-accuracy location tracking on mobile devices. Students and teachers must grant location permissions for the system to work.

## Proposed Changes

---

### Database Layer

#### [MODIFY] [schema.sql](file:///d:/pro/my_app/backend/schema.sql)
Add the following tables and modifications:
- Add `class_id` to `students` table.
- [NEW] `live_sessions` table: `id`, `teacher_id`, `subject_id`, `class_id`, `start_time`, `end_time`, `latitude`, `longitude`, `radius`, `is_active`.
- [NEW] `live_attendance` table: `id`, `student_id`, `session_id`, `status`, `timestamp`, `distance`, `latitude`, `longitude`.

---

### Backend Layer (PHP)

#### [NEW] [LiveAttendanceModel.php](file:///d:/pro/my_app/backend/models/LiveAttendanceModel.php)
Implement methods for:
- Creating a session (`start_session`).
- Updating teacher location (`update_location`).
- Ending a session (`end_session`).
- Marking attendance (`mark_attendance`).
- Fetching active sessions for a student's class.
- Fetching attendance history for teachers and students.

#### [NEW] [LiveAttendanceController.php](file:///d:/pro/my_app/backend/controllers/LiveAttendanceController.php)
Expose the following endpoints:
- `POST /attendance/start_session`
- `POST /attendance/update_location`
- `POST /attendance/end_session`
- `GET /attendance/active_sessions` (filtered by class_id)
- `POST /attendance/mark_live`
- `GET /attendance/history/student`
- `GET /attendance/history/teacher`
- `GET /attendance/session_details`

#### [MODIFY] [index.php](file:///d:/pro/my_app/backend/index.php)
Register the new routes.

---

### Frontend Layer (Flutter)

#### [NEW] [live_attendance_service.dart](file:///d:/pro/my_app/lib/services/live_attendance_service.dart)
API wrapper for the new live attendance endpoints.

#### [NEW] [teacher_live_session_screen.dart](file:///d:/pro/my_app/lib/screens/attendance/teacher_live_session_screen.dart)
- Form to start a session (subject, class, radius).
- Real-time location updates using `Geolocator`.
- Display of students who have marked attendance in the current session.
- Button to end session.

#### [NEW] [student_active_sessions_screen.dart](file:///d:/pro/my_app/lib/screens/attendance/student_active_sessions_screen.dart)
- List of active sessions for the student's class.
- "Mark Attendance" button that triggers geofence validation.
- Haversine distance calculation logic.

#### [NEW] [live_attendance_history_screen.dart](file:///d:/pro/my_app/lib/screens/attendance/live_attendance_history_screen.dart)
- Dashboards for both roles to view past attendance records.

#### [MODIFY] [navigation_bar.dart](file:///d:/pro/my_app/lib/widgets/navigation_bar.dart) (or equivalent)
Add entry points for the new Live Attendance feature.

---

## Open Questions

1. **Haversine Implementation**: Should I implement the formula manually on the backend for verification even if the frontend calculates it, or should the backend trust the frontend's distance value? *I'll implement it on both for security.*
2. **Auto-expire**: Should sessions automatically expire after a certain time, or only manual? *I'll add an `end_time` logic.*

## Verification Plan

### Automated Tests
- Test PHP endpoints using `curl` or a test script:
  - Create session -> Verify in DB.
  - Mark attendance within range -> Success.
  - Mark attendance out of range -> Failure.
  - End session -> Session becomes inactive.

### Manual Verification
- Run Flutter app in two instances (or emulator with location spoofing).
- Teacher starts session.
- Student marks attendance from various locations (mocked) to verify geofencing.
- Verify records appear correctly in both dashboards.
