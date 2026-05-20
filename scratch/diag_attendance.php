<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$studentId = '618';
$normalize = "TRIM(LEADING '0' FROM REPLACE(%s, 'S', ''))";
$idMatch = sprintf($normalize, $studentId);

echo "--- Student Info ---\n";
$st = $db->query("SELECT * FROM students WHERE $idMatch = TRIM(LEADING '0' FROM REPLACE(student_id, 'S', ''))");
print_r($st->fetch(PDO::FETCH_ASSOC));

echo "\n--- Attendance Records for Student $studentId ---\n";
$st = $db->query("SELECT a.*, subj.name as subject_name, sess.session_type 
                 FROM attendance a 
                 LEFT JOIN subjects subj ON a.subject_id = subj.id 
                 LEFT JOIN attendance_sessions sess ON a.session_id = sess.id
                 WHERE " . sprintf($normalize, "a.student_id") . " = $idMatch");
while ($row = $st->fetch(PDO::FETCH_ASSOC)) {
    echo "{$row['date']} | {$row['subject_name']} | Status: {$row['status']} | Type: {$row['session_type']} | SessionID: {$row['session_id']}\n";
}

echo "\n--- Live Attendance Records ---\n";
$st = $db->query("SELECT la.*, subj.name as subject_name 
                 FROM live_attendance la 
                 JOIN live_sessions ls ON la.session_id = ls.id
                 JOIN subjects subj ON ls.subject_id = subj.id
                 WHERE " . sprintf($normalize, "la.student_id") . " = $idMatch");
while ($row = $st->fetch(PDO::FETCH_ASSOC)) {
    echo "Live | {$row['subject_name']} | Status: {$row['status']} | SessionID: {$row['session_id']}\n";
}

echo "\n--- All Sessions for Subject 'Mobile Computing' ---\n";
$st = $db->query("SELECT sess.* FROM attendance_sessions sess JOIN subjects s ON sess.subject_id = s.id WHERE s.name LIKE '%Mobile Computing%'");
while ($row = $st->fetch(PDO::FETCH_ASSOC)) {
    echo "ID: {$row['id']} | Class: {$row['class_id']} | Type: {$row['session_type']} | Date: {$row['date']}\n";
}
