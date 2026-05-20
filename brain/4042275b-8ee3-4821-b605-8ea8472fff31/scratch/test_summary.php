<?php
spl_autoload_register(function ($class) {
    $file = 'd:/my_app/backend/' . str_replace('\\', '/', $class) . '.php';
    if (file_exists($file)) {
        require_once $file;
    }
});

use Models\AttendanceModel;

$model = new AttendanceModel();
$studentId = '618';

foreach([1, 6] as $sem) {
    echo "--- SEMESTER $sem SUMMARY ---\n";
    try {
        $summary = $model->getStudentSummary($studentId, $sem);
        echo "Count: " . count($summary['subjects']) . "\n";
        foreach($summary['subjects'] as $s) {
            echo "- {$s['name']}: {$s['attended']}/{$s['total']}\n";
        }
    } catch (Exception $e) { echo "Error: " . $e->getMessage() . "\n"; }
    echo "\n";
}
?>
