<?php
$db = new PDO('mysql:host=localhost;dbname=smart_campus_new', 'root', '');
print_r($db->query("SELECT semester, COUNT(*) FROM attendance GROUP BY semester")->fetchAll(PDO::FETCH_ASSOC));
print_r($db->query("SELECT semester, COUNT(*) FROM live_attendance GROUP BY semester")->fetchAll(PDO::FETCH_ASSOC));
print_r($db->query("SELECT semester, COUNT(*) FROM attendance_sessions GROUP BY semester")->fetchAll(PDO::FETCH_ASSOC));
print_r($db->query("SELECT semester, COUNT(*) FROM live_sessions GROUP BY semester")->fetchAll(PDO::FETCH_ASSOC));
?>
