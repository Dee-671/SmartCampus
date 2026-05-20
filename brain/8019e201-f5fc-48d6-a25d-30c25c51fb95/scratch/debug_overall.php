<?php
require_once 'backend/core/Database.php';
require_once 'backend/models/PerformanceModel.php';

$model = new \Models\PerformanceModel();
$res = $model->getStudentPerformance('618');
echo "Overall Score: " . $res['overall_score'] . "\n";
echo "Breakdown:\n";
print_r($res['breakdown']);
