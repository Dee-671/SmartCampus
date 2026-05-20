<?php
require_once 'd:/my_app/backend/core/Database.php';
use Core\Database;

$db = Database::getInstance();

$stmt = $db->query("SELECT u.id as user_id, u.name, u.email, u.profile_pic, t.id as teacher_id, t.id as teacher_db_id, t.department, u.role,
                         GROUP_CONCAT(CONCAT(s.name, ' (', UPPER(TRIM(sa.class_id)), ')') SEPARATOR ', ') as assignments,
                         GROUP_CONCAT(sa.id SEPARATOR ',') as assignment_ids
                         FROM users u 
                         JOIN teachers t ON u.id = t.user_id 
                         LEFT JOIN subject_assignments sa ON t.id = sa.teacher_id
                         LEFT JOIN subjects s ON sa.subject_id = s.id
                         GROUP BY u.id
                         ORDER BY u.name ASC");
$teachers = $stmt->fetchAll(PDO::FETCH_ASSOC);

echo "JSON RESPONSE:\n";
echo json_encode(["status" => "success", "data" => $teachers]);
