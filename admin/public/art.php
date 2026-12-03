<?php

declare(strict_types=1);

$id = $_GET['id'] ?? '';
if (!is_string($id) || !preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $id, $match)) {
    http_response_code(404);
    exit;
}
require dirname(__DIR__) . '/src/bootstrap.php';
if (usesSupabase()) {
    try {
        // Public releases resolve without a session. Only editors may preview staged files.
        $client = supabase();
        $asset = $client->rpc('rr_asset_v1', ['p_id' => $id], false);
        $token = null;
        $private = !is_array($asset);
        if ($private) {
            startSession();
            requireAdmin();
            $asset = $client->rpc('rr_asset_v1', ['p_id' => $id]);
            $token = $client->token();
        }
        if (!is_array($asset) || !is_string($asset['path'] ?? null) || !preg_match('~^[a-f0-9]{32}\.(png|jpg|webp)/[a-f0-9]{64}$~D', $asset['path']) || !is_string($asset['sha256'] ?? null) || !is_string($asset['mime'] ?? null)) { http_response_code(404); exit; }
        $bytes = $client->send('GET', '/storage/v1/object/rr-art/' . $asset['path'], null, $token);
        if (hash('sha256', $bytes) !== $asset['sha256'] || strlen($bytes) !== ($asset['bytes'] ?? null)) throw new RuntimeException('Artwork integrity check failed.');
        header('Content-Type: ' . $asset['mime']);
        header('X-Content-Type-Options: nosniff');
        header("Content-Security-Policy: default-src 'none'; sandbox");
        header('Cache-Control: ' . ($private ? 'no-store' : 'public, max-age=31536000, immutable'));
        header('Access-Control-Allow-Origin: *');
        echo $bytes;
    } catch (Throwable $error) { http_response_code(404); }
    exit;
}
$path = dirname(__DIR__) . '/storage/uploads/' . $id;
if (!is_file($path)) {
    http_response_code(404);
    exit;
}
header('Content-Type: ' . ['png' => 'image/png', 'jpg' => 'image/jpeg', 'webp' => 'image/webp'][$match[1]]);
header('X-Content-Type-Options: nosniff');
header('Access-Control-Allow-Origin: *');
header("Content-Security-Policy: default-src 'none'; sandbox");
header('Cache-Control: public, max-age=31536000, immutable');
header('Content-Length: ' . filesize($path));
readfile($path);
