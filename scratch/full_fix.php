<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
echo "Repairing Schema & Propagating Semesters...\n";
try {
    $tables = ['attendance', 'attendance_sessions', 'live_sessions', 'live_attendance'];
    foreach ($tables as $t) {
        $check = $db->query("SHOW COLUMNS FROM `$t` LIKE 'semester'");
        if ($check->rowCount() == 0) {
            $db->exec("ALTER TABLE `$t` ADD COLUMN semester INT DEFAULT 1");
            echo "Added semester to $t\n";
        }
    }

    // 1. Manual Attendance
    $count1 = $db->exec("UPDATE attendance a JOIN attendance_sessions s ON a.session_id = s.id SET a.semester = s.semester WHERE a.semester IS NULL OR a.semester = 1");
    echo "Updated $count1 manual records.\n";

    // 2. Live Attendance
    $count2 = $db->exec("UPDATE live_attendance la JOIN live_sessions s ON la.session_id = s.id SET la.semester = s.semester");
    echo "Updated $count2 live records.\n";

    echo "Done.\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
