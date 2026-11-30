<?php

declare(strict_types=1);

require __DIR__ . '/src/bootstrap.php';
try {
    startSession();
    requireAdmin();
    requireCsrf();
    if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'POST') {
        respond(['error' => 'Method not allowed.'], 405);
    }
    $file = $_FILES['art'] ?? null;
    if (!is_array($file) || ($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_string($file['tmp_name']) || !is_uploaded_file($file['tmp_name'])) {
        respond(['error' => 'Choose a PNG, JPEG, or WebP image up to 5 MB.'], 422);
    }
    if ($file['size'] > 5 * 1024 * 1024) {
        respond(['error' => 'Artwork must be at most 5 MB.'], 422);
    }
    $info = @getimagesize($file['tmp_name']);
    $extensions = ['image/png' => 'png', 'image/jpeg' => 'jpg', 'image/webp' => 'webp'];
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']);
    if ($info === false || !is_string($mime) || !isset($extensions[$mime]) || $info['mime'] !== $mime || $info[0] > 4096 || $info[1] > 4096 || $info[0] < 1 || $info[1] < 1) {
        respond(['error' => 'Use a valid PNG, JPEG, or WebP, no larger than 4096 × 4096 pixels. SVG uploads are not supported.'], 422);
    }
    $folder = __DIR__ . '/storage/uploads';
    if (!is_dir($folder) && !mkdir($folder, 0755, true) && !is_dir($folder)) {
        throw new RuntimeException('Cannot create upload folder.');
    }
    $id = bin2hex(random_bytes(16)) . '.' . $extensions[$mime];
    if (!move_uploaded_file($file['tmp_name'], $folder . '/' . $id)) {
        throw new RuntimeException('Cannot save artwork.');
    }
    respond(['art' => '/art.php?id=' . $id]);
} catch (Throwable $error) {
    error_log((string) $error);
    respond(['error' => 'Upload failed. Please try again.'], 500);
}
