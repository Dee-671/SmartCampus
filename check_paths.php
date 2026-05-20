<?php
require_once 'backend/core/Database.php';
use Core\Database;

try {
    $db = Database::getInstance();
    $tables = [
        'question_papers' => 'file_path',
        'notes' => 'file_path',
        'announcements' => 'file_path'
    ];

    foreach ($tables as $table => $column) {
        echo "\nTable: $table\n";
        echo "ID | Title | File Path\n";
        echo "---|-------|----------\n";
        $stmt = $db->query("SELECT id, title, $column as file_path FROM $table ORDER BY id DESC LIMIT 5");
        while ($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
            echo $row['id'] . " | " . $row['title'] . " | " . $row['file_path'] . "\n";
        }
    }
} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
