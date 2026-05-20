<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $tables = ['users', 'students', 'teachers', 'subjects', 'attendance', 'attendance_sessions'];
    
    foreach ($tables as $table) {
        echo "Table: $table\n";
        try {
            $stmt = $db->query("DESCRIBE `$table`");
            while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
                echo "  - {$row['Field']} ({$row['Type']})\n";
            }
        } catch (Exception $e) {
            echo "  Error: " . $e->getMessage() . "\n";
        }
        echo "\n";
    }
} catch (Exception $e) {
    echo "Connection Error: " . $e->getMessage() . "\n";
}
