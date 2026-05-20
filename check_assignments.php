<?php
require_once 'backend/core/Database.php';
$db = Core\Database::getInstance();
$stmt = $db->query("SELECT * FROM subject_assignments WHERE teacher_id = 1 AND class_id = 'MCA(FYIP)'");
print_r($stmt->fetchAll(PDO::FETCH_ASSOC));
