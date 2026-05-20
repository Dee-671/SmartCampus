<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- TRIGGERS ---\n";
$stmt = $db->query("SHOW TRIGGERS");
print_r($stmt->fetchAll());

echo "\n--- FOREIGN KEYS ---\n";
$stmt = $db->query("SELECT TABLE_NAME, COLUMN_NAME, CONSTRAINT_NAME, REFERENCED_TABLE_NAME, REFERENCED_COLUMN_NAME 
                    FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
                    WHERE REFERENCED_TABLE_SCHEMA = 'smart_campus_new'");
print_r($stmt->fetchAll());
