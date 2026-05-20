<?php
require_once 'backend/core/Database.php';
require_once 'backend/core/Controller.php';
require_once 'backend/controllers/AnnouncementController.php';

use Controllers\AnnouncementController;

// Mock session
session_start();
$_SESSION['user_id'] = 1; 
$_SESSION['role'] = 'teacher';

class MockAnnouncementController extends AnnouncementController {
    public function test() {
        ob_start();
        $this->getAudienceContext();
        return ob_get_clean();
    }
    
    // Override Auth checking for test
    public function getAudienceContext() {
        $userId = $_SESSION['user_id'];
        $role = $_SESSION['role'];
        $classes = [];
        try {
            $stmt = $this->db->query("SELECT DISTINCT class_id FROM students WHERE class_id IS NOT NULL AND class_id != ''");
            $classes = array_merge($classes, $stmt->fetchAll(\PDO::FETCH_COLUMN) ?: []);
        } catch (\Exception $e) { echo "Err1: ".$e->getMessage(); }
        
        try {
            $stmt = $this->db->query("SELECT DISTINCT class_id FROM subject_assignments WHERE class_id IS NOT NULL AND class_id != ''");
            $classes = array_merge($classes, $stmt->fetchAll(\PDO::FETCH_COLUMN) ?: []);
        } catch (\Exception $e) { echo "Err2: ".$e->getMessage(); }

        $normalizedClasses = [];
        foreach ($classes as $c) {
            $normalized = $this->normalizeClass($c);
            if ($normalized) $normalizedClasses[] = $normalized;
        }
        $finalClasses = array_unique($normalizedClasses);
        if (empty($finalClasses)) {
            $finalClasses = ["FALLBACK_1", "FALLBACK_2"];
        }
        echo json_encode($finalClasses);
    }
}

$c = new MockAnnouncementController();
$c->test();
