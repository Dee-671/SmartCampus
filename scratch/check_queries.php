<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $stmt = $db->query("SELECT q.id, q.user_id, u.name, u.role, q.title FROM queries q JOIN users u ON q.user_id = u.id");
    $queries = $stmt->fetchAll();
    echo "Queries in database:\n";
    foreach ($queries as $q) {
        echo "- ID: {$q['id']} | User: {$q['name']} (ID: {$q['user_id']}, Role: {$q['role']}) | Title: {$q['title']}\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
