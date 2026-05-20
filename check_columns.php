<?php
require_once 'backend/core/Database.php';
use Core\Database;

header('Content-Type: text/plain');

try {
    $db = Database::getInstance();
    $tables = ['attendance_sessions', 'notifications', 'attendance'];
    
    foreach ($tables as $table) {
        echo "Structure of table: $table\n";
        try {
            $stmt = $db->query("SHOW COLUMNS FROM `$table`");
            $cols = $stmt->fetchAll(PDO::FETCH_ASSOC);
            foreach ($cols as $col) {
                echo " - " . $col['Field'] . " (" . $col['Type'] . ")\n";
            }
        } catch (Exception $e) {
            echo " Error fetching columns for $table: " . $e->getMessage() . "\n";
        }
        echo "\n";
    }
    
    echo "Testing addNotification manually...\n";
    try {
        $stmt = $db->prepare("INSERT INTO notifications (user_id, title, message, type) VALUES (?, ?, ?, ?)");
        $stmt->execute([1, 'Test Title', 'Test Message', 'Alert']);
        echo " Success: Row inserted into notifications.\n";
    } catch (Exception $e) {
        echo " Failed to insert into notifications: " . $e->getMessage() . "\n";
    }

} catch (Exception $e) {
    echo "Master Error: " . $e->getMessage();
}
