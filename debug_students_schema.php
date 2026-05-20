<?php
require_once __DIR__ . '/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$table = "students";
try {
    $stmt = $db->query("DESCRIBE $table");
    $cols = $stmt->fetchAll(PDO::FETCH_ASSOC);
    echo "Table: $table\n";
    foreach ($cols as $c) {
        echo "- " . $c['Field'] . " (" . $c['Type'] . ")\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
