<?php
error_reporting(E_ALL);
ini_set('display_errors', 1);

require_once 'backend/core/Database.php';
require_once 'backend/core/Controller.php';
require_once 'backend/models/PerformanceModel.php';

use Models\PerformanceModel;

try {
    echo "Initializing PerformanceModel...\n";
    $model = new PerformanceModel();
    echo "PerformanceModel initialized.\n";

    $classId = isset($argv[1]) ? $argv[1] : 'MCA(FYIP)'; // Using a likely valid class from history
    echo "Testing getClassPerformance for class: $classId\n";
    
    $data = $model->getClassPerformance($classId);
    echo "Success! Results: " . count($data) . " students found.\n";
} catch (Throwable $e) {
    echo "CRASH DETECTED:\n";
    echo "Message: " . $e->getMessage() . "\n";
    echo "File: " . $e->getFile() . " on line " . $e->getLine() . "\n";
    echo "Trace:\n" . $e->getTraceAsString() . "\n";
}
