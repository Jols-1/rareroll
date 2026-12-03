<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
header('X-Content-Type-Options: nosniff');
try {
    if (!config()['apk_distribution_enabled']) respond(['releases' => []]);
    $store = new ApkReleases(dirname(__DIR__) . '/storage/releases');
    $releases = [];
    foreach ($store->read()['releases'] as $entry) {
        if (($entry['status'] ?? '') !== 'published') continue;
        $releases[] = ApkReleases::validate($entry);
    }
    usort($releases, static fn (array $a, array $b): int => $b['build'] <=> $a['build']);
    respond(['releases' => $releases]);
} catch (Throwable $error) {
    respond(['releases' => []], 503);
}
