<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$papers = $db->query("SELECT * FROM question_papers")->fetchAll(PDO::FETCH_ASSOC);
$teachers = $db->query("SELECT * FROM teachers")->fetchAll(PDO::FETCH_ASSOC);
$users = $db->query("SELECT id, name, role FROM users")->fetchAll(PDO::FETCH_ASSOC);

echo "<h1>Database Dump</h1>";

echo "<h2>Question Papers (" . count($papers) . ")</h2>";
echo "<pre>" . print_r($papers, true) . "</pre>";

echo "<h2>Teachers (" . count($teachers) . ")</h2>";
echo "<pre>" . print_r($teachers, true) . "</pre>";

echo "<h2>Users (" . count($users) . ")</h2>";
echo "<pre>" . print_r($users, true) . "</pre>";
