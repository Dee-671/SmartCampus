<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT * FROM students");
$data = $stmt->fetchAll(PDO::FETCH_ASSOC);
foreach ($data as $r) {
    echo "ID: {$r['id']}, User: {$r['user_id']}, StudentID: {$r['student_id']}, Class: {$r['class_id']}\n";
}
