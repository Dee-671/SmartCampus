<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT student_id, semester, COUNT(*) as cnt FROM live_attendance GROUP BY student_id, semester");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
