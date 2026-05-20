<?php
namespace {
    $_GET['class_id'] = 'MCA(FYIP)';
    $_GET['semester'] = 6;
    $_GET['subject_id'] = 2; // Web Technology
    
    require 'backend/core/Database.php';
    require 'backend/core/Controller.php';
    require 'backend/models/PerformanceModel.php';
    
    $_SESSION['role'] = 'admin';
    $_SESSION['user_id'] = 1;
}

namespace Middlewares {
    class AuthMiddleware {
        public static function check($roles) { return true; }
    }
}

namespace {
    require 'backend/controllers/PerformanceController.php';
    $pc = new \Controllers\PerformanceController();
    ob_start();
    $pc->getClassPerformance();
    $json = ob_get_clean();
    echo "API RESPONSE:\n";
    print_r(json_decode($json, true));
}
?>
