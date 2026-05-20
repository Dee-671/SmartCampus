<?php
require_once 'backend/core/Database.php';
require_once 'backend/models/LiveAttendanceModel.php';

use Models\LiveAttendanceModel;

$db = \Core\Database::getInstance();
$model = new LiveAttendanceModel();

// Let's assume user_id 1 is the teacher (or adjust based on what we find)
$userId = 1; 

// Check if teacher exists
$stmt = $db->prepare("SELECT id, user_id FROM teachers WHERE user_id = ?");
$stmt->execute([$userId]);
$teacher = $stmt->fetch();

if (!$teacher) {
    echo "Teacher profile not found for User ID $userId. Creating one...\n";
    $stmt = $db->prepare("INSERT INTO teachers (user_id, teacher_id, department) VALUES (?, ?, ?)");
    $stmt->execute([$userId, 'T1001', 'Computer Science']);
    $teacherId = $db->lastInsertId();
} else {
    $teacherId = $teacher['id'];
}

echo "Teacher ID found: $teacherId\n";

$assignments = $model->getTeacherAssignments($teacherId);

if (empty($assignments)) {
    echo "No assignments found. Seeding...\n";
    $subjectId = $model->getOrCreateSubject('Mathematics', 'MATH101');
    $model->ensureAssignment($teacherId, $subjectId, 'MCA-1');
    $assignments = $model->getTeacherAssignments($teacherId);
}

echo "Assignments found: " . count($assignments) . "\n";
print_r($assignments);
