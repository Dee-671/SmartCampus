<?php
require_once 'backend/core/Database.php';
require_once 'backend/models/PerformanceModel.php';

use Models\PerformanceModel;

try {
    $model = new PerformanceModel();
    // Use a known student ID or 0 to test
    $data = $model->getStudentPerformance('S12345'); 
    echo json_encode($data);
} catch (Throwable $e) {
    echo "ERROR: " . $e->getMessage() . "\n" . $e->getTraceAsString();
}
