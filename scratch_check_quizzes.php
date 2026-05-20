<?php
require 'backend/core/Database.php';
$db = \Core\Database::getInstance();
print_r($db->query("SELECT id, title, status, end_time FROM quizzes")->fetchAll(PDO::FETCH_ASSOC));
?>
