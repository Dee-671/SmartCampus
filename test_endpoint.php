<?php
namespace Middlewares {
    class AuthMiddleware {
        public static function check($roles) { return true; }
    }
}
namespace {
    session_start();
    $_SESSION['user_id'] = 3;
    $_SESSION['role'] = 'teacher';
    $_GET['student_id'] = '618';
    $_GET['quiz_id'] = 2;

    require 'backend/core/Controller.php';
    require 'backend/controllers/QuizController.php';
    require 'backend/core/Database.php';
    require 'backend/models/QuizModel.php';

    $c = new \Controllers\QuizController();
    $c->getAttemptDetails();
}
