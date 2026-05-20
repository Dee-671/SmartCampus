<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();
$stmt = $db->query("SELECT id, time_slot FROM timetable");
$rows = $stmt->fetchAll();

echo "--- Time Slot Formats in DB ---\n";
foreach ($rows as $row) {
    echo "ID: {$row['id']} | Raw Slot: '{$row['time_slot']}'\n";
}
?>
