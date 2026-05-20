<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->prepare("SELECT COUNT(*) FROM attendance WHERE student_id = '618'");
$stmt->execute();
echo "ID 618: " . $stmt->fetchColumn() . " records\n";
