<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
try {
    $stmt = $db->query("DESCRIBE notifications");
    print_r($stmt->fetchAll());
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
