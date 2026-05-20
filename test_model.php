<?php
require_once 'backend/core/Database.php';
require_once 'backend/models/AttendanceModel.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $model = new AttendanceModel();
    
    // Find a student
    $student = $db->query("SELECT student_id FROM students LIMIT 1")->fetch();
    if (!$student) {
        echo "No student found in DB!\n";
        exit;
    }
    
    $studentId = $student['student_id'];
    echo "Testing summary for student: $studentId\n";
    
    $summary = $model->getStudentSummary($studentId);
    echo "Summary Data:\n";
    print_r($summary);
    
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
