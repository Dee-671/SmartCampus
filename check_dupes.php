<?php
try {
    $db = new PDO('mysql:host=127.0.0.1;dbname=smart_campus', 'root', '');
    $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);

    echo "Schema of subject_assignments:\n";
    $stmt = $db->query("DESCRIBE subject_assignments");
    while($row = $stmt->fetch(PDO::FETCH_ASSOC)) {
        echo "{$row['Field']} | {$row['Type']} | {$row['Key']}\n";
    }

    echo "\nDuplicate entries check:\n";
    $stmt = $db->query("SELECT teacher_id, subject_id, class_id, COUNT(*) as count 
                        FROM subject_assignments 
                        GROUP BY teacher_id, subject_id, class_id 
                        HAVING count > 1");
    $dupes = $stmt->fetchAll(PDO::FETCH_ASSOC);
    if (empty($dupes)) {
        echo "No logical duplicates found in table.\n";
    } else {
        foreach ($dupes as $d) {
            echo "Teacher {$d['teacher_id']}, Subject {$d['subject_id']}, Class {$d['class_id']} appears {$d['count']} times.\n";
        }
    }

} catch (Exception $e) {
    echo "Error: " . $e->getMessage();
}
