<?php
require_once __DIR__ . '/backend/core/Database.php';

use Core\Database;

try {
    $db = Database::getInstance();
    $tableName = "live_sessions";
    $stmt = $db->query("DESCRIBE $tableName");
    $columns = $stmt->fetchAll(PDO::FETCH_ASSOC);

    echo "Table structure for $tableName:\n";
    foreach ($columns as $column) {
        echo "- " . $column['Field'] . " (" . $column['Type'] . ")\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
