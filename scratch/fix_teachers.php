<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

try {
    // 1. Lowercase all roles in users table
    $db->exec("UPDATE users SET role = LOWER(role)");
    echo "Normalized roles in users table.\n";

    // 2. Find users with role 'teacher' who are NOT in the teachers table
    $stmt = $db->query("SELECT id, name FROM users WHERE role = 'teacher' AND id NOT IN (SELECT user_id FROM teachers)");
    $missing = $stmt->fetchAll();

    foreach ($missing as $user) {
        $userId = $user['id'];
        $teacherId = 'T' . time() . rand(10, 99);
        $stmt = $db->prepare("INSERT INTO teachers (user_id, teacher_id, department) VALUES (?, ?, 'General')");
        $stmt->execute([$userId, $teacherId]);
        echo "Fixed missing teacher record for: " . $user['name'] . "\n";
    }

    echo "Repair completed successfully.\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
