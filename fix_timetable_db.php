<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "Checking 'timetable' table...\n";
    
    // Check if class_id exists
    $columns = $db->query("SHOW COLUMNS FROM timetable")->fetchAll(PDO::FETCH_COLUMN);
    
    if (!in_array('class_id', $columns)) {
        echo "Adding 'class_id' column...\n";
        $db->exec("ALTER TABLE timetable ADD COLUMN class_id VARCHAR(50) NOT NULL AFTER subject_id");
    } else {
        echo "'class_id' already exists.\n";
    }

    if (!in_array('start_time', $columns)) {
        echo "Adding 'start_time' column...\n";
        $db->exec("ALTER TABLE timetable ADD COLUMN start_time TIME AFTER day");
    }
    
    if (!in_array('end_time', $columns)) {
        echo "Adding 'end_time' column...\n";
        $db->exec("ALTER TABLE timetable ADD COLUMN end_time TIME AFTER start_time");
    }

    echo "Migration completed successfully.\n";

} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
