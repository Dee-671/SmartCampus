<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

try {
    $db->exec("UPDATE users SET role = 'teacher' WHERE name = 'usha' OR email = 'usha@gmail.com'");
    echo "Ensured usha is teacher in users table.\n";

    $stmt = $db->query("SELECT id, name FROM users WHERE name = 'usha'");
    $user = $stmt->fetch(PDO::FETCH_ASSOC);
    if (!$user) {
        echo "Usha not found in users!\n";
        exit;
    }
    
    $userId = $user['id'];
    echo "Found usha with ID: $userId\n";

    // Check if already in teachers
    $check = $db->prepare("SELECT id FROM teachers WHERE user_id = ?");
    $check->execute([$userId]);
    if ($check->fetch()) {
        echo "Usha already in teachers table.\n";
    } else {
        $teacherId = 'T' . time();
        $stmt = $db->prepare("INSERT INTO teachers (user_id, teacher_id, department) VALUES (?, ?, 'General')");
        if ($stmt->execute([$userId, $teacherId])) {
            echo "Successfully inserted usha into teachers table.\n";
        } else {
            echo "Failed to insert usha into teachers table. Error: ";
            print_r($stmt->errorInfo());
        }
    }

} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
