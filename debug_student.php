<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "SEARCHING_FOR_DEEPTI\n";
    $stmt = $db->prepare("SELECT u.id as user_id, u.name, u.email, u.role, s.student_id as roll_no, s.class_id, s.course 
                          FROM users u 
                          LEFT JOIN students s ON u.id = s.user_id 
                          WHERE u.name LIKE '%Deepti%' OR s.student_id = '618' OR s.student_id = '53'");
    $stmt->execute();
    $results = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    foreach ($results as $r) {
        echo "--- USER RECORD ---\n";
        echo "User ID: {$r['user_id']}\n";
        echo "Name: {$r['name']}\n";
        echo "Email: {$r['email']}\n";
        echo "Role: {$r['role']}\n";
        echo "Roll No: " . ($r['roll_no'] ?? 'N/A') . "\n";
        echo "Class: " . ($r['class_id'] ?? 'N/A') . "\n";
        echo "------------------\n\n";
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
