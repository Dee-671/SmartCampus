<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

echo "--- USERS TABLE ---\n";
$stmt = $db->query("SELECT id, name, email, role FROM users");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));

echo "\n--- TEACHERS TABLE ---\n";
$stmt = $db->query("SELECT * FROM teachers");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));

echo "\n--- TEACHER LIST QUERY RESULT ---\n";
$stmt = $db->query("SELECT u.id as user_id, u.name, u.email, t.id as teacher_id
                     FROM users u 
                     JOIN teachers t ON u.id = t.user_id");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
