<?php
require_once 'backend/core/Database.php';

use Core\Database;

try {
    $db = Database::getInstance();

    // 1. Support Subcategories
    $db->exec("CREATE TABLE IF NOT EXISTS support_subcategories (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(100) NOT NULL,
        main_category ENUM('Academic', 'Technical', 'Administrative', 'Other') DEFAULT 'Other'
    ) ENGINE=InnoDB");

    // 2. FAQs
    $db->exec("CREATE TABLE IF NOT EXISTS faqs (
        id INT AUTO_INCREMENT PRIMARY KEY,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        category ENUM('Academic', 'Technical', 'Administrative', 'Other') DEFAULT 'Other',
        subcategory_id INT,
        role_visibility ENUM('all', 'student', 'teacher', 'admin') DEFAULT 'all',
        is_important TINYINT(1) DEFAULT 0,
        is_trending TINYINT(1) DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (subcategory_id) REFERENCES support_subcategories(id) ON DELETE SET NULL
    ) ENGINE=InnoDB");

    // 3. Queries (Tickets)
    $db->exec("CREATE TABLE IF NOT EXISTS queries (
        id INT AUTO_INCREMENT PRIMARY KEY,
        user_id INT NOT NULL,
        title VARCHAR(255) NOT NULL,
        description TEXT NOT NULL,
        category VARCHAR(100) DEFAULT 'General',
        status ENUM('Pending', 'In Progress', 'Resolved', 'Closed') DEFAULT 'Pending',
        priority ENUM('Low', 'Medium', 'High', 'Urgent') DEFAULT 'Medium',
        resolved_by INT,
        resolved_at DATETIME,
        resolution_summary TEXT,
        first_response_at DATETIME,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY (resolved_by) REFERENCES users(id) ON DELETE SET NULL
    ) ENGINE=InnoDB");

    // 4. Messages (Query Chat)
    $db->exec("CREATE TABLE IF NOT EXISTS messages (
        id INT AUTO_INCREMENT PRIMARY KEY,
        query_id INT NOT NULL,
        sender_id INT NOT NULL,
        message TEXT NOT NULL,
        attachment_path VARCHAR(255),
        timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (query_id) REFERENCES queries(id) ON DELETE CASCADE,
        FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB");

    // 5. Query History
    $db->exec("CREATE TABLE IF NOT EXISTS query_history (
        id INT AUTO_INCREMENT PRIMARY KEY,
        query_id INT NOT NULL,
        action VARCHAR(100) NOT NULL,
        performed_by INT NOT NULL,
        remarks TEXT,
        timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (query_id) REFERENCES queries(id) ON DELETE CASCADE,
        FOREIGN KEY (performed_by) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB");

    // 6. FAQ Feedback
    $db->exec("CREATE TABLE IF NOT EXISTS faq_feedback (
        faq_id INT NOT NULL,
        user_id INT NOT NULL,
        feedback ENUM('helpful', 'not_helpful') NOT NULL,
        PRIMARY KEY (faq_id, user_id),
        FOREIGN KEY (faq_id) REFERENCES faqs(id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    ) ENGINE=InnoDB");

    // 7. Campus Contacts
    $db->exec("CREATE TABLE IF NOT EXISTS campus_contacts (
        id INT AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(100) NOT NULL,
        department VARCHAR(100),
        designation VARCHAR(100),
        email VARCHAR(100),
        phone VARCHAR(20)
    ) ENGINE=InnoDB");

    // --- SAMPLE DATA ---
    
    // Subcategories
    $db->exec("INSERT IGNORE INTO support_subcategories (id, name, main_category) VALUES 
        (1, 'Exams & Results', 'Academic'),
        (2, 'WiFi & Network', 'Technical'),
        (3, 'Fee Payment', 'Administrative'),
        (4, 'Hostel Life', 'Other')");

    // FAQs (Genuine Questions)
    $db->exec("INSERT IGNORE INTO faqs (question, answer, category, subcategory_id, role_visibility, is_important, is_trending) VALUES 
        ('How can I view my semester results?', 'Navigate to the \"Performance\" tab on your dashboard. Results are published there as soon as they are verified by the department.', 'Academic', 1, 'all', 1, 1),
        ('What should I do if the campus WiFi is not connecting?', 'Ensure you are using your official student credentials. If the issue persists, visit the IT center on the ground floor or raise a technical ticket here.', 'Technical', 2, 'student', 0, 1),
        ('How do I pay my semester fees online?', 'Go to the \"Administrative\" section, click on \"Fee Management\", and select \"Pay Online\". You can use UPI, Credit Card, or Net Banking.', 'Administrative', 3, 'all', 1, 0),
        ('Can I change my elective subject after the deadline?', 'Elective changes are only permitted within the first week of the semester with approval from your HOD.', 'Academic', 1, 'student', 0, 0)");

    // Campus Contacts
    $db->exec("INSERT IGNORE INTO campus_contacts (name, department, designation, email, phone) VALUES 
        ('Dr. Sharma', 'Examination Cell', 'Chief Controller', 'exam.cell@university.ac.in', '+91 98765 43210'),
        ('Mr. Rahul', 'IT Support', 'System Admin', 'it.support@university.ac.in', '+91 91234 56789'),
        ('Ms. Priya', 'Accounts', 'Senior Clerk', 'accounts@university.ac.in', '+91 98888 77777')");

    echo "✅ Support Module Schema & Sample Data initialized successfully!\n";
} catch (Exception $e) {
    echo "❌ Error: " . $e->getMessage() . "\n";
}
