<?php
require_once 'backend/core/Database.php';

$db = (new Core\Database())->connect();

$tables = ['live_sessions', 'live_attendance'];
foreach ($tables as $table) {
    $res = $db->query("SHOW TABLES LIKE '$table'");
    if ($res->rowCount() > 0) {
        echo "Table $table exists.\n";
    } else {
        echo "Table $table DOES NOT exist.\n";
    }
}

$res = $db->query("SHOW COLUMNS FROM students LIKE 'class_id'");
if ($res->rowCount() > 0) {
    echo "Column class_id exists in students table.\n";
} else {
    echo "Column class_id DOES NOT exist in students table.\n";
}
