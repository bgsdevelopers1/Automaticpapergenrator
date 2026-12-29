<?php
header('Content-Type: application/json');
require_once(__DIR__ . '/initialize.php');
require_once(__DIR__ . '/classes/DBConnection.php');

$db = new DBConnection();
$res = $db->conn->query('SELECT 1 AS ok');
if ($res && $res->num_rows > 0) {
    http_response_code(200);
    echo json_encode([
        'status' => 'ok',
        'database' => 'cloudflare_d1',
        'connected' => true,
    ]);
} else {
    http_response_code(503);
    echo json_encode([
        'status' => 'error',
        'database' => 'cloudflare_d1',
        'connected' => false,
        'error' => $db->conn->error ?? 'Connection failed',
    ]);
}
?>
