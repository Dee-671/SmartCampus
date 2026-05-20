<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT id, user_id, student_id, class_id FROM students");
$data = $stmt->fetchAll(PDO::FETCH_ASSOC);
file_put_contents('scratch/debug_students.json', json_encode($data, JSON_PRETTY_PRINT));
echo "Dumped " . count($data) . " students.\n";
