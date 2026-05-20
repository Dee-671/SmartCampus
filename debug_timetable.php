<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- Timetable Data ---\n";
$stmt = $db->query("SELECT t.*, s.name as subject, u.name as teacher 
                    FROM timetable t 
                    LEFT JOIN subjects s ON t.subject_id = s.id 
                    LEFT JOIN teachers tc ON t.teacher_id = tc.id 
                    LEFT JOIN users u ON tc.user_id = u.id");
$rows = $stmt->fetchAll();
foreach ($rows as $row) {
    echo "ID: {$row['id']} | Teacher: {$row['teacher']} (ID: {$row['teacher_id']}) | Subject: {$row['subject']} | Class: {$row['class_id']} | Day: {$row['day']}\n";
}

echo "\n--- Current Teacher Info ---\n";
$stmt = $db->query("SELECT t.id, u.name, u.email FROM teachers t JOIN users u ON t.user_id = u.id");
$teachers = $stmt->fetchAll();
foreach ($teachers as $t) {
    echo "Teacher ID in DB: {$t['id']} | Name: {$t['name']} | Email: {$t['email']}\n";
}
?>
