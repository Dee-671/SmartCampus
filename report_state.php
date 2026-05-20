<?php
require_once __DIR__ . '/backend/core/Database.php';
use Core\Database;

header('Content-Type: text/plain');

try {
    $db = Database::getInstance();
    
    echo "--- TEACHERS ---\n";
    $teachers = $db->query("SELECT t.id, u.name, t.teacher_id FROM teachers t JOIN users u ON t.user_id = u.id")->fetchAll(PDO::FETCH_ASSOC);
    print_r($teachers);
    
    echo "\n--- STUDENTS ---\n";
    $students = $db->query("SELECT s.id, u.name, s.student_id, s.class_id FROM students s JOIN users u ON s.user_id = u.id")->fetchAll(PDO::FETCH_ASSOC);
    print_r($students);
    
    echo "\n--- ASSIGNMENTS ---\n";
    $assignments = $db->query("SELECT sa.teacher_id, sa.class_id, s.name as subject FROM subject_assignments sa JOIN subjects s ON sa.subject_id = s.id")->fetchAll(PDO::FETCH_ASSOC);
    print_r($assignments);

} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
