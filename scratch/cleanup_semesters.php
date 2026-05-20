<?php
/**
 * Database Cleanup Script
 * Wipes all semester-bound data except for Semester 6.
 */

$host = "localhost";
$user = "root";
$pass = "";
$dbname = "smart_campus_new";

try {
    $pdo = new PDO("mysql:host=$host;dbname=$dbname", $user, $pass);
    $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

    echo "Starting cleanup of non-Semester 6 data...\n";

    $tables = [
        'timetable',
        'notes',
        'quizzes',
        'date_sheets',
        'assignments',
        'attendance',
        'subject_assignments',
        'marks',
        'attendance_sessions'
    ];

    foreach ($tables as $table) {
        // Check if column exists before deleting
        $stmt = $pdo->query("SHOW COLUMNS FROM `$table` LIKE 'semester'");
        if ($stmt->fetch()) {
            $count = $pdo->exec("DELETE FROM `$table` WHERE semester != 6 OR semester IS NULL");
            echo "Deleted $count rows from $table (where semester != 6).\n";
        } else {
            echo "Skipping $table (no semester column found).\n";
        }
    }

    echo "Cleanup complete. Only Semester 6 data remains.\n";

} catch (PDOException $e) {
    die("Error during cleanup: " . $e->getMessage() . "\n");
}
