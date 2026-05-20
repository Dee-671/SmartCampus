<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "Current Subjects:\n";
    $stmt = $db->query("SELECT * FROM subjects");
    $subjects = $stmt->fetchAll();
    foreach ($subjects as $s) {
        echo "ID: {$s['id']} | Name: {$s['name']} | Code: {$s['code']}\n";
    }
    
    echo "\nCurrent Teachers:\n";
    $stmt = $db->query("SELECT t.id, u.name FROM teachers t JOIN users u ON t.user_id = u.id");
    $teachers = $stmt->fetchAll();
    foreach ($teachers as $t) {
        echo "ID: {$t['id']} | Name: {$t['name']}\n";
    }
    
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
