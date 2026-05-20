<?php
require_once 'backend/core/Database.php';
require_once 'backend/models/AttendanceModel.php';

$db = \Core\Database::getInstance();
$studentId = '618';

// 1. Get student class
$st = $db->prepare("SELECT class_id FROM students WHERE TRIM(LEADING '0' FROM REPLACE(student_id, 'S', '')) = ?");
$st->execute([$studentId]);
$classId = $st->fetchColumn();
echo "Class: $classId\n";

// 2. Get subjects and teachers
$stmt = $db->prepare("SELECT TRIM(s.name) as name, 
                            MIN(s.id) as subject_id,
                            t.id as teacher_id,
                            u.name as teacher_name 
                            FROM subjects s 
                            JOIN subject_assignments sa ON s.id = sa.subject_id 
                            JOIN teachers t ON sa.teacher_id = t.id 
                            JOIN users u ON t.user_id = u.id 
                            WHERE LOWER(TRIM(sa.class_id)) = LOWER(TRIM(?))
                            GROUP BY LOWER(TRIM(s.name)), t.id");
$stmt->execute([$classId]);
$subjects = $stmt->fetchAll();

$model = new \Models\AttendanceModel();
$idMatchTemplate = "TRIM(LEADING '0' FROM REPLACE(%s, 'S', ''))";
$idMatch = sprintf($idMatchTemplate, "'$studentId'");
$colMatch = sprintf($idMatchTemplate, "%s");

foreach ($subjects as $sub) {
    $subjectName = $sub['name'];
    $teacherId = $sub['teacher_id'];
    $teacherName = $sub['teacher_name'];
    
    $sql = "
        SELECT 
            COUNT(DISTINCT session_id) as total,
            SUM(is_attended) as attended
        FROM (
            SELECT 
                CONCAT('manual_', s.id) as session_id,
                MAX(CASE WHEN a.status IN ('Present', 'Late') THEN 1 ELSE 0 END) as is_attended
            FROM attendance_sessions s
            JOIN subjects sub ON s.subject_id = sub.id
            LEFT JOIN attendance a ON s.id = a.session_id AND " . sprintf($colMatch, "a.student_id") . " = $idMatch
            WHERE LOWER(TRIM(sub.name)) = LOWER(TRIM(?)) AND s.teacher_id = ?
            AND (REPLACE(LOWER(s.class_id), ' ', '') = REPLACE(LOWER(?), ' ', '') OR a.id IS NOT NULL)
            GROUP BY s.id

            UNION ALL

            SELECT 
                CONCAT('live_', s.id) as session_id,
                MAX(CASE WHEN la.status IN ('Present', 'Late') THEN 1 ELSE 0 END) as is_attended
            FROM live_sessions s
            JOIN subjects sub ON s.subject_id = sub.id
            LEFT JOIN live_attendance la ON s.id = la.session_id AND " . sprintf($colMatch, "la.student_id") . " = $idMatch
            WHERE LOWER(TRIM(sub.name)) = LOWER(TRIM(?)) AND s.teacher_id = ?
            AND (REPLACE(LOWER(s.class_id), ' ', '') = REPLACE(LOWER(?), ' ', '') OR la.id IS NOT NULL)
            GROUP BY s.id

            UNION ALL

            SELECT 
                CONCAT('legacy_', MIN(a.id)) as session_id,
                MAX(CASE WHEN a.status IN ('Present', 'Late') THEN 1 ELSE 0 END) as is_attended
            FROM attendance a
            JOIN subjects sub ON a.subject_id = sub.id
            WHERE LOWER(TRIM(sub.name)) = LOWER(TRIM(?)) AND a.teacher_id = ? AND a.session_id IS NULL AND " . sprintf($colMatch, "a.student_id") . " = $idMatch
            GROUP BY a.date
        ) as combined
    ";
    
    $stStats = $db->prepare($sql);
    $stStats->execute([
        $subjectName, $teacherId, $classId, // Manual
        $subjectName, $teacherId, $classId, // Live
        $subjectName, $teacherId            // Legacy
    ]);
    $stats = $stStats->fetch();
    echo "Teacher: $teacherName, Subject: $subjectName, Total: {$stats['total']}, Attended: {$stats['attended']}\n";
}
