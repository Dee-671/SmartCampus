<?php
require_once __DIR__ . '/backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    
    echo "Updating live_sessions table...\n";
    $db->exec("ALTER TABLE live_sessions ADD COLUMN marking_mode VARCHAR(20) DEFAULT 'Strict' AFTER duration_minutes");
    $db->exec("ALTER TABLE live_sessions ADD COLUMN source VARCHAR(50) DEFAULT 'LiveModule' AFTER marking_mode");
    $db->exec("ALTER TABLE live_sessions ADD COLUMN extension_log TEXT NULL AFTER source");
    $db->exec("ALTER TABLE live_sessions ADD COLUMN total_max_duration INT DEFAULT 60 AFTER extension_log");
    echo "Success: live_sessions columns added.\n";

    echo "Updating live_attendance table...\n";
    $db->exec("ALTER TABLE live_attendance ADD COLUMN verification_type VARCHAR(20) DEFAULT 'GPS' AFTER longitude");
    echo "Success: live_attendance columns added.\n";

} catch (Exception $e) {
    echo "Error applying column updates: " . $e->getMessage() . "\n";
}
