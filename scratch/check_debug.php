<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- Teachers ---\n";
$teachers = $db->query("SELECT * FROM teachers")->fetchAll();
print_r($teachers);

echo "\n--- Students ---\n";
$students = $db->query("SELECT * FROM students")->fetchAll();
print_r($students);

echo "\n--- Users (Students only) ---\n";
$users = $db->query("SELECT id, name, role FROM users WHERE role = 'student'")->fetchAll();
print_r($users);

echo "\n--- Subject Assignments ---\n";
$assignments = $db->query("SELECT * FROM subject_assignments")->fetchAll();
print_r($assignments);

echo "\n--- Deepti Search ---\n";
$deepti = $db->query("SELECT id, name, role FROM users WHERE name LIKE '%deepti%'")->fetchAll();
print_r($deepti);
