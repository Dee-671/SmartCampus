<?php
$db = new PDO('mysql:host=localhost;dbname=smart_campus_new', 'root', '');

$rollNo = '618';
$classId = 'MCA(FYIP)';

echo "Updating student profile...\n";
$db->prepare("UPDATE students SET semester = 6 WHERE TRIM(LEADING '0' FROM REPLACE(student_id, 'S', '')) = ?")
   ->execute([$rollNo]);

echo "Updating attendance records...\n";
$db->prepare("UPDATE attendance SET semester = 6 WHERE TRIM(LEADING '0' FROM REPLACE(student_id, 'S', '')) = ?")
   ->execute([$rollNo]);
$db->prepare("UPDATE live_attendance SET semester = 6 WHERE TRIM(LEADING '0' FROM REPLACE(student_id, 'S', '')) = ?")
   ->execute([$rollNo]);

echo "Updating sessions for class $classId...\n";
$db->prepare("UPDATE attendance_sessions SET semester = 6 WHERE LOWER(TRIM(class_id)) = LOWER(?)")
   ->execute([$classId]);
$db->prepare("UPDATE live_sessions SET semester = 6 WHERE LOWER(TRIM(class_id)) = LOWER(?)")
   ->execute([$classId]);

echo "Updating subject assignments for class $classId...\n";
$db->prepare("UPDATE subject_assignments SET semester = 6 WHERE LOWER(TRIM(class_id)) = LOWER(?)")
   ->execute([$classId]);

echo "Done. All data for student $rollNo and class $classId shifted to Semester 6.\n";
?>
