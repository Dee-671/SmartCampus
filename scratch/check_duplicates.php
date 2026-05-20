<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$stmt = $db->prepare("SELECT class_id, subject_id, teacher_id, COUNT(*) as count 
                      FROM subject_assignments 
                      GROUP BY class_id, subject_id, teacher_id 
                      HAVING count > 1");
$stmt->execute();
$duplicates = $stmt->fetchAll();

if (empty($duplicates)) {
    echo "No direct duplicates in subject_assignments found.\n";
} else {
    echo "Found duplicates in subject_assignments:\n";
    print_r($duplicates);
}

// Check for same subject name/id in getContext result
$stmt = $db->prepare("SELECT sa.class_id, s.id as subject_id, s.name as subject_name 
                      FROM subject_assignments sa 
                      JOIN subjects s ON sa.subject_id = s.id 
                      JOIN teachers t ON sa.teacher_id = t.id");
$stmt->execute();
$assignments = $stmt->fetchAll();

$context = [];
foreach ($assignments as $row) {
    $classId = $row['class_id'];
    if (!isset($context[$classId])) {
        $context[$classId] = [];
    }
    $context[$classId][] = [
        "id" => (string)$row['subject_id'],
        "name" => $row['subject_name']
    ];
}

foreach ($context as $class => $subjects) {
    $ids = array_column($subjects, 'id');
    $counts = array_count_values($ids);
    foreach ($counts as $id => $count) {
        if ($count > 1) {
            echo "Class '$class' has subject ID '$id' multiple times ($count entries).\n";
        }
    }
}
?>
