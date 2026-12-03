<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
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
    $image = ContentTransfer::image($file['tmp_name'], is_string($_POST['legacyId'] ?? null) ? $_POST['legacyId'] : null);
    if (usesSupabase()) {
        ContentTransfer::stage(supabase(), $file['tmp_name'], $image);
        respond(['art' => '/art.php?id=' . $image['id']]);
    }
    $folder = dirname(__DIR__) . '/storage/uploads';
    if (!is_dir($folder) && !mkdir($folder, 0700, true) && !is_dir($folder)) {
        throw new RuntimeException('Cannot create upload folder.');
    }
    $id = $image['id'];
    if (is_file($folder . '/' . $id)) {
        if (hash_file('sha256', $folder . '/' . $id) !== $image['sha256']) throw new DomainException('Artwork identity already exists with different content.');
        respond(['art' => '/art.php?id=' . $id]);
    }
    if (!move_uploaded_file($file['tmp_name'], $folder . '/' . $id)) {
        throw new RuntimeException('Cannot save artwork.');
    }
    respond(['art' => '/art.php?id=' . $id]);
} catch (BackendError $error) {
    respond(['error' => $error->getMessage()], $error->status);
} catch (DomainException $error) {
    respond(['error' => $error->getMessage()], 422);
} catch (Throwable $error) {
    error_log('RareRoll upload failed: ' . get_class($error));
    respond(['error' => 'Upload failed. Please try again.'], 500);
}
