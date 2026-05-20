<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();

echo "--- SEARCH BY STUDENT_ID = '8' ---\n";
$stmt = $db->prepare("SELECT * FROM live_attendance WHERE student_id = ?");
$stmt->execute(['8']);
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));

$stmt = $db->prepare("SELECT * FROM attendance WHERE student_id = ?");
$stmt->execute(['8']);
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));

echo "\n--- TEACHERS TABLE ---\n";
$teachers = $db->query("SELECT * FROM teachers")->fetchAll(PDO::FETCH_ASSOC);
print_r($teachers);
