<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
echo "Propagating Semesters...\n";
try {
    // 1. Manual Attendance
    $count1 = $db->exec("UPDATE attendance a JOIN attendance_sessions s ON a.session_id = s.id SET a.semester = s.semester WHERE a.semester IS NULL OR a.semester = 1");
    echo "Updated $count1 manual records.\n";

    // 2. Live Attendance (if we add semester column there later, but for now we join in queries)
    // Actually, live_attendance doesn't have a semester column yet, we join with live_sessions in the queries.
    // But wait! My repairSchema added it to ALL tables.
    $check = $db->query("SHOW COLUMNS FROM live_attendance LIKE 'semester'");
    if ($check->rowCount() > 0) {
        $count2 = $db->exec("UPDATE live_attendance la JOIN live_sessions s ON la.session_id = s.id SET la.semester = s.semester");
        echo "Updated $count2 live records.\n";
    }

    echo "Done.\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
