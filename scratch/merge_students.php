<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
echo "Starting Merge...\n";
try {
    $stmt = $db->query("SELECT user_id, GROUP_CONCAT(id) as ids FROM students GROUP BY user_id HAVING COUNT(*) > 1");
    $dups = $stmt->fetchAll();
    foreach ($dups as $d) {
        $ids = explode(',', $d['ids']);
        $bestId = $ids[0];
        $maxLen = 0;
        foreach ($ids as $id) {
            $st = $db->prepare('SELECT student_id FROM students WHERE id = ?');
            $st->execute([$id]);
            $sid = $st->fetchColumn();
            $norm = ltrim(str_replace('S', '', $sid), '0');
            if (strlen($norm) > $maxLen) {
                $maxLen = strlen($norm);
                $bestId = $id;
            }
        }
        echo "Keeping Student ID " . $bestId . " for user " . $d['user_id'] . "\n";
        foreach ($ids as $id) {
            if ($id != $bestId) {
                $db->prepare('DELETE FROM students WHERE id = ?')->execute([$id]);
            }
        }
    }
    echo "Done.\n";
} catch (Exception $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
