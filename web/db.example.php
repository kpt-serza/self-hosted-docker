<?php
// Přesuň mimo document root nebo integruj do vlastního bootstrapu.
$password = file_get_contents(getenv('DB_PASSWORD_FILE'));
$pdo = new PDO('mysql:host=' . getenv('DB_HOST') . ';dbname=' . getenv('DB_NAME') . ';charset=utf8mb4', getenv('DB_USER'), trim($password), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
