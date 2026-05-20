<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $stmt = $db->query("DESCRIBE timetable");
    $columns = $stmt->fetchAll();
    echo "Columns in 'timetable' table:\n";
    foreach ($columns as $col) {
        echo "- {$col['Field']} ({$col['Type']})\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
