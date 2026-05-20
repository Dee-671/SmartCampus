<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT semester, COUNT(*) as count FROM live_attendance GROUP BY semester");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
