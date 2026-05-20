<?php
require_once __DIR__ . '/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

try {
    echo "--- assignments table ---\n";
    $stmt = $db->query("DESCRIBE assignments");
    print_r($stmt->fetchAll(PDO::FETCH_ASSOC));

    echo "\n--- assignment_submissions table ---\n";
    $stmt = $db->query("DESCRIBE assignment_submissions");
    print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
