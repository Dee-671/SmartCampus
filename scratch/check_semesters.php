<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT semester, COUNT(*) as count FROM attendance_sessions GROUP BY semester");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
