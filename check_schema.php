<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $tables = ['timetable', 'teachers', 'subjects', 'students', 'users'];
    
    foreach ($tables as $table) {
        echo "\nTable: $table\n";
        $stmt = $db->query("DESCRIBE $table");
        while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
            echo "{$row['Field']} | {$row['Type']} | {$row['Null']} | {$row['Key']}\n";
        }
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
