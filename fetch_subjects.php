<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("SELECT * FROM subjects");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
