<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT * FROM live_attendance WHERE student_id LIKE '%618%' OR student_id = '2'");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
