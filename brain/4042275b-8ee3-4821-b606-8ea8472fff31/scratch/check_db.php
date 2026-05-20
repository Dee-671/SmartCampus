<?php
$db = new PDO('mysql:host=localhost;dbname=smart_campus_new', 'root', '');
print_r($db->query("SELECT id, class_id, subject_id, semester FROM attendance_sessions LIMIT 10")->fetchAll(PDO::FETCH_ASSOC));
?>
