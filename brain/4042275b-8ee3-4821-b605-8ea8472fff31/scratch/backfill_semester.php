<?php
$db = new PDO('mysql:host=localhost;dbname=smart_campus_new', 'root', '');

echo "Backfilling attendance table...\n";
$stmt = $db->exec("UPDATE attendance a 
                  JOIN attendance_sessions s ON a.session_id = s.id 
                  SET a.semester = s.semester 
                  WHERE a.session_id IS NOT NULL");
echo "Updated $stmt rows in attendance.\n";

echo "Backfilling live_attendance table...\n";
$stmt = $db->exec("UPDATE live_attendance la 
                  JOIN live_sessions ls ON la.session_id = ls.id 
                  SET la.semester = ls.semester 
                  WHERE la.session_id IS NOT NULL");
echo "Updated $stmt rows in live_attendance.\n";

echo "Done.\n";
?>
