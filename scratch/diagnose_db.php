<?php
require_once 'backend/core/Database.php';

use Core\Database;

$db = Database::getInstance();

echo "--- USERS ---\n";
$users = $db->query("SELECT id, name, email, role FROM users")->fetchAll();
print_r($users);

echo "\n--- TEACHERS ---\n";
$teachers = $db->query("SELECT id, user_id, employee_id, department FROM teachers")->fetchAll();
print_r($teachers);

echo "\n--- SUBJECT ASSIGNMENTS ---\n";
$assignments = $db->query("SELECT * FROM subject_assignments")->fetchAll();
print_r($assignments);

echo "\n--- SUBJECTS ---\n";
$subjects = $db->query("SELECT * FROM subjects")->fetchAll();
print_r($subjects);
?>
