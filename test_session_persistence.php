<?php
require_once __DIR__ . '/backend/core/Database.php';
require_once __DIR__ . '/backend/models/LiveAttendanceModel.php';
require_once __DIR__ . '/backend/models/User.php';

use Core\Database;
use Models\LiveAttendanceModel;
use Models\User;

$db = Database::getInstance();
$model = new LiveAttendanceModel();
$userModel = new User();

$classId = "PL-TEST-101";

echo "--- SESSION PERSISTENCE TEST ---\n";

// 1. Create a session
echo "Phase 1: Creating session for $classId...\n";
$sessionId = $model->startSession(
    1, // teacher_id
    1, // subject_id
    $classId, 
    "Lab-A", 
    28.123, 
    77.456, 
    100, // radius
    15, // duration
    'Strict'
);
echo "Result: Created Session ID $sessionId\n\n";

// 2. Initial Discovery check
echo "Phase 2: Discovery check (Expected: Found)...\n";
$session = $model->getActiveSession($classId);
if ($session) {
    echo "Result: SUCCESS - Session is visible.\n\n";
} else {
    echo "Result: FAILURE - Session not found.\n\n";
    exit;
}

// 3. Simulate Teacher Logout (Invalidate Token)
echo "Phase 3: Simulating teacher logout (Invalidating token for ID 1)...\n";
$db->prepare("UPDATE users SET session_token = 'INVALIDATED', expires_at = NOW() - INTERVAL 1 HOUR WHERE id = 1")
   ->execute();
echo "Token invalidated.\n\n";

// 4. Persistence Discovery check
echo "Phase 4: Persistence check (Expected: Still Found)...\n";
$session = $model->getActiveSession($classId);
if ($session) {
    echo "Result: SUCCESS - Session remains active after logout!\n\n";
} else {
    echo "Result: FAILURE - Session disappeared after logout.\n\n";
}

echo "--- TEST COMPLETE ---\n";
