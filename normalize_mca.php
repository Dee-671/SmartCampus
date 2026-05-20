<?php
require_once 'backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

try {
    $db->beginTransaction();

    // List of tables and columns to normalize
    $targets = [
        'students' => 'class_id',
        'subject_assignments' => 'class_id',
        'attendance' => 'class_id', // If exists
        'timetable' => 'class_id'
    ];

    $affectedTotal = 0;

    foreach ($targets as $table => $column) {
        $check = $db->query("SHOW COLUMNS FROM `$table` LIKE '$column'");
        if ($check->rowCount() > 0) {
            echo "Processing $table.$column...\n";
            
            if ($table === 'subject_assignments') {
                // Specialized merge for subject_assignments to avoid duplicate keys
                $stmt = $db->query("SELECT * FROM subject_assignments WHERE UPPER(class_id) LIKE '%MCA%'");
                $rows = $stmt->fetchAll();
                foreach ($rows as $row) {
                    if ($row['class_id'] !== 'MCA(FYIP)') {
                        // Check if a canonical version already exists for this teacher/subject
                        $checkStmt = $db->prepare("SELECT id FROM subject_assignments WHERE teacher_id = ? AND subject_id = ? AND class_id = 'MCA(FYIP)'");
                        $checkStmt->execute([$row['teacher_id'], $row['subject_id']]);
                        if ($checkStmt->fetch()) {
                            // Delete the duplicate variant
                            $db->prepare("DELETE FROM subject_assignments WHERE id = ?")->execute([$row['id']]);
                            $affectedTotal++;
                        } else {
                            // Safe to update
                            $db->prepare("UPDATE subject_assignments SET class_id = 'MCA(FYIP)' WHERE id = ?")->execute([$row['id']]);
                            $affectedTotal++;
                        }
                    }
                }
            } else {
                // Standard update for other tables
                $sql = "UPDATE `$table` 
                        SET `$column` = 'MCA(FYIP)' 
                        WHERE UPPER(`$column`) LIKE '%MCA%' AND `$column` != 'MCA(FYIP)'";
                $stmt = $db->prepare($sql);
                $stmt->execute();
                $affectedTotal += $stmt->rowCount();
            }
        }
    }

    $db->commit();
    echo "\nSuccess! Normalized $affectedTotal total records to 'MCA(FYIP)'.\n";

} catch (\Exception $e) {
    if ($db->inTransaction()) $db->rollBack();
    echo "Error: " . $e->getMessage() . "\n";
}
?>
