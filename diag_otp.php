<?php
require_once 'backend/core/Database.php';
use Core\Database;

header('Content-Type: text/plain');

try {
    $db = Database::getInstance();
    
    // Check columns in users table
    echo "Checking users table columns...\n";
    $stmt = $db->query("SHOW COLUMNS FROM users");
    $columns = $stmt->fetchAll(PDO::FETCH_ASSOC);
    print_r($columns);
    
    // Check time mismatch
    echo "\nChecking time mismatch...\n";
    $phpTime = date('Y-m-d H:i:s');
    $stmt = $db->query("SELECT NOW() as db_time");
    $dbTime = $stmt->fetchColumn();
    
    echo "PHP Time: $phpTime\n";
    echo "DB Time:  $dbTime\n";
    
    // Check if target user has OTP
    echo "\nChecking OTP for d838801@gmail.com...\n";
    $stmt = $db->prepare("SELECT reset_otp, otp_expires_at, NOW() as current_db_time FROM users WHERE email = ?");
    $stmt->execute(['d838801@gmail.com']);
    $user = $stmt->fetch(PDO::FETCH_ASSOC);
    print_r($user);
    
    if ($user) {
        $expiry = $user['otp_expires_at'];
        $now = $user['current_db_time'];
        if ($expiry > $now) {
            echo "OTP is VALID in DB.\n";
        } else {
            echo "OTP is EXPIRED in DB.\n";
        }
    } else {
        echo "User not found.\n";
    }

} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
