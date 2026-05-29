<?php
require_once 'd:/my_app/backend/core/Database.php';
require_once 'd:/my_app/backend/models/Announcement.php';
use Core\Database;
use Models\Announcement;

$db = Database::getInstance();
$announcementModel = new Announcement();

echo "=== USERS ===\n";
$users = $db->query("SELECT id, name, role FROM users")->fetchAll(PDO::FETCH_ASSOC);
print_r($users);

echo "=== ADMIN STUDENT/TEACHER RECORDS ===\n";
$adm_stud = $db->query("SELECT * FROM students WHERE user_id = 5")->fetchAll(PDO::FETCH_ASSOC);
$adm_teach = $db->query("SELECT * FROM teachers WHERE user_id = 5")->fetchAll(PDO::FETCH_ASSOC);
echo "Admin Student Record:\n"; print_r($adm_stud);
echo "Admin Teacher Record:\n"; print_r($adm_teach);

echo "\n=== ANNOUNCEMENTS AND TARGETS ===\n";
$announcements = $db->query("SELECT a.*, at.target_type, at.target_value 
                             FROM announcements a 
                             LEFT JOIN announcement_targets at ON a.id = at.announcement_id")->fetchAll(PDO::FETCH_ASSOC);
print_r($announcements);

echo "\n=== SIMULATING getForUser FOR EACH USER ===\n";
foreach ($users as $user) {
    echo "User: {$user['name']} (ID: {$user['id']}, Role: {$user['role']})\n";
    $role = $user['role'];
    $userId = $user['id'];
    
    // Fetch profile context if student/teacher
    $department = null;
    $classId = null;
    $subjectIds = [];
    $semester = null;
    
    if ($role === 'student') {
        $stmt = $db->prepare("SELECT student_id, class_id, course, semester FROM students WHERE user_id = ? ORDER BY id DESC LIMIT 1");
        $stmt->execute([$userId]);
        $student = $stmt->fetch();
        if ($student) {
            $classId = $student['class_id'];
            $department = $student['course'];
            $semester = $student['semester'];
            $studentRawId = $student['student_id'];

            $stmt = $db->prepare("SELECT DISTINCT subject_id FROM attendance WHERE student_id = ? AND semester = ?");
            $stmt->execute([$studentRawId, $semester]);
            $subjectIds = $stmt->fetchAll(PDO::FETCH_COLUMN) ?: [];
        }
    } else if ($role === 'teacher') {
        $stmt = $db->prepare("SELECT id, department FROM teachers WHERE user_id = ?");
        $stmt->execute([$userId]);
        $teacher = $stmt->fetch();
        if ($teacher) {
            $department = $teacher['department'];
            $teacherId = $teacher['id'];
            
            $stmt = $db->prepare("SELECT DISTINCT subject_id FROM subject_assignments WHERE teacher_id = ?");
            $stmt->execute([$teacherId]);
            $subjectIds = $stmt->fetchAll(PDO::FETCH_COLUMN) ?: [];
        }
    }
    
    $results = $announcementModel->getForUser($userId, $role, $department, $classId, $subjectIds, $semester);
    foreach ($results as $res) {
        echo "  - [ID: {$res['id']}] Title: '{$res['title']}', Creator: '{$res['creator_name']}'\n";
    }
}
