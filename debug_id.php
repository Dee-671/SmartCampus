<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();

echo "--- LOOKUP BY STUDENT_ID = 53 ---\n";
$stmt = $db->prepare("SELECT u.name, u.email, s.* FROM students s JOIN users u ON s.user_id = u.id WHERE s.student_id = ?");
$stmt->execute(['53']);
print_r($stmt->fetch(PDO::FETCH_ASSOC));

echo "\n--- LOOKUP BY USER_ID = 53 ---\n";
$stmt = $db->prepare("SELECT u.name, u.email, s.* FROM students s JOIN users u ON s.user_id = u.id WHERE u.id = ?");
$stmt->execute([53]);
print_r($stmt->fetch(PDO::FETCH_ASSOC));
