<?php
require_once 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$ids = ['2', 'S000002', 's000002', '02', '000002'];
foreach ($ids as $id) {
    $stmt = $db->prepare("SELECT COUNT(*) FROM attendance WHERE student_id = ?");
    $stmt->execute([$id]);
    echo "ID $id: " . $stmt->fetchColumn() . " records\n";
}
