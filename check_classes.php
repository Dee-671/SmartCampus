<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- Students Classes ---\n";
try {
    $stmt = $db->query("SELECT DISTINCT class_id FROM students");
    print_r($stmt->fetchAll(PDO::FETCH_COLUMN));
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}

echo "\n--- Subject Assignments Classes ---\n";
try {
    $stmt = $db->query("SELECT DISTINCT class_id FROM subject_assignments");
    print_r($stmt->fetchAll(PDO::FETCH_COLUMN));
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}

echo "\n--- Timetable Classes ---\n";
try {
    $stmt = $db->query("SELECT DISTINCT class_id FROM timetable");
    print_r($stmt->fetchAll(PDO::FETCH_COLUMN));
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
?>
