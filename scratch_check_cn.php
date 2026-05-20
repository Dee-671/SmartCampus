<?php
require 'backend/core/Database.php';
$db = \Core\Database::getInstance();
echo 'Quizzes for Subject 3 (Computer Networks):' . "\n";
print_r($db->query("SELECT id, title, subject_id, status FROM quizzes WHERE subject_id = 3")->fetchAll(PDO::FETCH_ASSOC));
echo "\nAssignments for Subject 3:\n";
print_r($db->query("SELECT id, title, subject_id FROM assignments WHERE subject_id = 3")->fetchAll(PDO::FETCH_ASSOC));
?>
