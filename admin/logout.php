<?php
require_once __DIR__ . '/auth/admin_session.php';
session_unset();
session_destroy();
header("Location: auth/login.php");
exit();
?>
