<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "Student Table Content:\n";
    $stmt = $db->query("SELECT s.student_id, u.name, s.class_id FROM students s JOIN users u ON s.user_id = u.id");
    while ($row = $stmt->fetch()) {
        echo "ID: {$row['student_id']} | Name: {$row['name']} | Class: {$row['class_id']}\n";
    }
    
    echo "\nActive Sessions:\n";
    $stmt = $db->query("SELECT id, class_id, is_active, start_time, end_time FROM live_sessions WHERE is_active = 1");
    while ($row = $stmt->fetch()) {
        echo "Session ID: {$row['id']} | Class: {$row['class_id']} | Start: {$row['start_time']} | End: {$row['end_time']}\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
