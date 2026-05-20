<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$stmt = $db->query("SELECT * FROM quizzes");
$quizzes = $stmt->fetchAll(PDO::FETCH_ASSOC);

echo "QUIZZES IN DATABASE:\n";
print_r($quizzes);

$stmt = $db->query("SELECT * FROM teachers");
$teachers = $stmt->fetchAll(PDO::FETCH_ASSOC);
echo "\nTEACHERS IN DATABASE:\n";
print_r($teachers);

$stmt = $db->query("SELECT * FROM subjects");
$subjects = $stmt->fetchAll(PDO::FETCH_ASSOC);
echo "\nSUBJECTS IN DATABASE:\n";
print_r($subjects);
?>
