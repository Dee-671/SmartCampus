<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- Date Sheets Table ---\n";
try {
    $stmt = $db->query("SELECT * FROM date_sheets");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($rows);
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}

echo "\n--- Users Table (brief) ---\n";
try {
    $stmt = $db->query("SELECT id, name, role FROM users LIMIT 10");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($rows);
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}

echo "\n--- Test Join ---\n";
try {
    $stmt = $db->query("SELECT d.*, u.name as creator_name FROM date_sheets d JOIN users u ON d.created_by = u.id");
    $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
    echo "Count with JOIN: " . count($rows) . "\n";
    print_r($rows);
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
