<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
echo "Creating marks table...\n";
try {
    $db->exec("CREATE TABLE IF NOT EXISTS marks (
        id INT AUTO_INCREMENT PRIMARY KEY,
        student_id VARCHAR(50),
        subject_id INT,
        teacher_id INT,
        marks_obtained DECIMAL(5,2),
        max_marks INT,
        semester INT DEFAULT 1,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    ) ENGINE=InnoDB");
    echo "Success!\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
