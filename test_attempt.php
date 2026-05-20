<?php
require 'backend/core/Database.php';
require 'backend/models/QuizModel.php';

$m = new \Models\QuizModel();
$res = $m->getAttemptDetails('618', 2);
echo json_encode($res);
