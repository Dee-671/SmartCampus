<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$stmt = $db->query("SELECT id, semester FROM live_sessions WHERE id IN (1, 2)");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
