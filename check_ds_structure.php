<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("DESCRIBE date_sheets");
$rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
echo json_encode($rows, JSON_PRETTY_PRINT);
