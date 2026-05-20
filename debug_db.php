<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $tables = ['users', 'students', 'teachers', 'subjects', 'subject_assignments', 'attendance'];
    
    foreach ($tables as $table) {
        echo "Table: $table\n";
        $stmt = $db->query("SELECT * FROM `$table` LIMIT 5");
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);
        if (empty($rows)) {
            echo "  (Empty)\n";
        } else {
            print_r($rows);
        }
        echo "\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
