<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
header('X-Content-Type-Options: nosniff');
header('Access-Control-Allow-Origin: *');
try {
    if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') {
        respond(['error' => 'Method not allowed.'], 405);
    }
    if (usesSupabase()) {
        $release = supabase()->rpc('rr_catalog_v1', [], false);
        if (!is_array($release)) respond(['error' => 'No catalog has been published yet.'], 404);
        respond(['version' => $release['version'] ?? null, 'publishedAt' => $release['publishedAt'] ?? null, 'catalog' => $release['catalog'] ?? null]);
    }
    $row = (new Store(database()))->row();
    if ($row['published'] === null) {
        respond(['error' => 'No catalog has been published yet.'], 404);
    }
    $data = Catalog::decode($row['published']);
    $data['cards'] = array_values(array_filter($data['cards'], fn ($card) => $card['enabled']));
    respond(['version' => $row['published_revision'], 'publishedAt' => $row['published_at'], 'catalog' => $data]);
} catch (Throwable $error) {
    error_log('RareRoll catalog failure: ' . get_class($error));
    respond(['error' => 'Catalog temporarily unavailable.'], 503);
}
