<?php

declare(strict_types=1);

$id = $_GET['id'] ?? '';
if (!is_string($id) || !preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $id, $match)) {
    http_response_code(404);
    exit;
}
$path = __DIR__ . '/storage/uploads/' . $id;
if (!is_file($path)) {
    http_response_code(404);
    exit;
}
header('Content-Type: ' . ['png' => 'image/png', 'jpg' => 'image/jpeg', 'webp' => 'image/webp'][$match[1]]);
header('X-Content-Type-Options: nosniff');
header("Content-Security-Policy: default-src 'none'; sandbox");
header('Cache-Control: public, max-age=31536000, immutable');
header('Content-Length: ' . filesize($path));
readfile($path);
