<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "--- Question Papers ---\n";
    $stmt = $db->query("SELECT * FROM question_papers");
    $papers = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($papers);
    
    echo "\n--- Subjects (First 5) ---\n";
    $stmt = $db->query("SELECT * FROM subjects LIMIT 5");
    $subjects = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($subjects);

} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
?>
