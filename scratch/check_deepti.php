<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$stmt = $db->prepare("SELECT * FROM users WHERE name LIKE '%deepti%'");
$stmt->execute();
$users = $stmt->fetchAll();

echo "Users matching 'deepti':\n";
print_r($users);

foreach ($users as $user) {
    $stmt = $db->prepare("SELECT * FROM students WHERE user_id = ?");
    $stmt->execute([$user['id']]);
    $student = $stmt->fetch();
    echo "Student record for user {$user['id']}:\n";
    print_r($student);
}
