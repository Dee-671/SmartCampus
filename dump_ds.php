<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("SELECT * FROM date_sheets");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
?>
