<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("SELECT t.id as teacher_db_id, t.user_id, t.teacher_id, t.department, u.name FROM teachers t JOIN users u ON t.user_id = u.id");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
