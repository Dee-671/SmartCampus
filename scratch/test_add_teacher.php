<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

$data = [
    'name' => 'Test Teacher',
    'email' => 'test' . time() . '@gmail.com',
    'password' => 'password123',
    'role' => 'Teacher', // Capitalized like Flutter sends
    'department' => 'Science',
    'teacher_id' => 'T' . time()
];

// Replicate addUser logic
$name = $data['name'];
$email = $data['email'];
$password = $data['password'];
$role = strtolower($data['role'] ?? 'student'); // My fix uses strtolower

try {
    $db->beginTransaction();
    $hashedPassword = password_hash($password, PASSWORD_BCRYPT);
    $stmt = $db->prepare("INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)");
    $stmt->execute([$name, $email, $hashedPassword, $role]);
    $userId = $db->lastInsertId();

    if ($role === 'teacher') {
        $stmt = $db->prepare("INSERT INTO teachers (user_id, teacher_id, department) VALUES (?, ?, ?)");
        $stmt->execute([$userId, $data['teacher_id'], $data['department']]);
    }
    $db->commit();
    echo "SUCCESS: Added $name with User ID $userId\n";
} catch (Exception $e) {
    if ($db->inTransaction()) $db->rollBack();
    echo "FAILURE: " . $e->getMessage() . "\n";
}
