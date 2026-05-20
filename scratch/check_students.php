<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    echo "--- Students with NULL or EMPTY class_id ---\n";
    $stmt = $db->query("SELECT u.name, s.class_id, s.user_id FROM users u JOIN students s ON u.id = s.user_id WHERE s.class_id IS NULL OR s.class_id = '' OR TRIM(s.class_id) = ''");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($rows);
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
