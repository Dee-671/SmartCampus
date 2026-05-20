<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "Healing teacher profiles...\n";

// Find users with role 'teacher' but no entry in teachers table
$stmt = $db->query("SELECT id, name FROM users WHERE role = 'teacher' AND id NOT IN (SELECT user_id FROM teachers)");
$orphans = $stmt->fetchAll();

foreach ($orphans as $o) {
    $userId = $o['id'];
    $name = $o['name'];
    $teacherId = 'T' . str_pad($userId, 4, '0', STR_PAD_LEFT);
    echo "Creating profile for $name (User ID $userId) -> Teacher ID $teacherId\n";
    $db->prepare("INSERT INTO teachers (user_id, teacher_id, department) VALUES (?, ?, ?)")
       ->execute([$userId, $teacherId, 'General']);
}

echo "Done.\n";
