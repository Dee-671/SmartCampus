<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("SHOW CREATE TABLE teachers");
print_r($stmt->fetch(PDO::FETCH_ASSOC));
