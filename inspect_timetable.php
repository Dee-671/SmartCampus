<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $stmt = $db->query("SHOW COLUMNS FROM timetable");
    $cols = $stmt->fetchAll(PDO::FETCH_ASSOC);
    file_put_contents('timetable_structure.txt', print_r($cols, true));
    echo "Columns saved to timetable_structure.txt\n";
} catch (Exception $e) {
    file_put_contents('timetable_structure.txt', "Error: " . $e->getMessage());
}
