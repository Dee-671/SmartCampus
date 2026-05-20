<?php
require 'backend/core/Database.php';
$db = \Core\Database::getInstance();
$token = $db->query("SELECT session_token FROM users WHERE session_token IS NOT NULL AND role IN ('teacher', 'admin') LIMIT 1")->fetchColumn();
echo "Token: $token\n";

$ch = curl_init();
curl_setopt($ch, CURLOPT_URL, "http://localhost/smart_campus/api/index.php/performance/class?class_id=MCA(FYIP)&subject_id=2&semester=6");
curl_setopt($ch, CURLOPT_RETURNTRANSFER, 1);
curl_setopt($ch, CURLOPT_HTTPHEADER, ["Authorization: Bearer $token"]);
$output = curl_exec($ch);
curl_close($ch);
echo "Output: $output\n";
?>
