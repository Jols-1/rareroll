<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli') exit(1);
$command = $argv[1] ?? '';
$folder = $argv[2] ?? '';
if (!in_array($command, ['export', 'verify'], true) || $folder === '') exit("Usage: php admin/bin/legacy.php export|verify PRIVATE_BUNDLE_DIRECTORY\n");
if ($command === 'export') {
    if (usesSupabase()) throw new RuntimeException('Select the preserved legacy MySQL configuration for export.');
    if (file_exists($folder)) throw new RuntimeException('Use a new, private export directory.');
    $db = database(); // Explicit legacy MySQL connection; never writes database rows.
    $db->beginTransaction();
    try { $row = (new Store($db))->row(); $db->commit(); }
    catch (Throwable $e) { $db->rollBack(); throw new RuntimeException('Cannot read legacy catalog.'); }
    $draft = Catalog::decode($row['draft']);
    $published = $row['published'] === null ? null : Catalog::decode($row['published']);
    if (!mkdir($folder, 0700, true) || !mkdir($folder . '/art', 0700)) throw new RuntimeException('Cannot create private export.');
    $assets = [];
    foreach ([$draft, $published] as $catalog) {
        if ($catalog === null) continue;
        foreach ($catalog['cards'] as $card) {
            if (!str_starts_with($card['art'], '/art.php?id=')) continue;
            $id = substr($card['art'], 12);
            if (!preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $id)) throw new DomainException('Invalid legacy art path.');
            $path = dirname(__DIR__) . '/storage/uploads/' . $id;
            if (is_link($path) || !is_file($path)) throw new DomainException('Missing legacy artwork.');
            $assets[$id] = ContentTransfer::image($path, $id);
            if (!copy($path, $folder . '/art/' . $id)) throw new RuntimeException('Cannot export artwork.');
        }
    }
    $bundle = ['format' => 'rareroll-legacy-v1', 'draft' => $draft, 'revision' => $row['revision'],
        'published' => $published, 'publishedRevision' => $row['published_revision'], 'publishedAt' => $row['published_at'], 'assets' => array_values($assets)];
    file_put_contents($folder . '/content.json', json_encode($bundle, JSON_THROW_ON_ERROR | JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
    chmod($folder . '/content.json', 0600);
} else {
    $raw = file_get_contents($folder . '/content.json');
    $bundle = json_decode($raw === false ? '' : $raw, true, 64, JSON_THROW_ON_ERROR);
    if (!is_array($bundle) || ($bundle['format'] ?? null) !== 'rareroll-legacy-v1' || !is_array($bundle['draft'] ?? null) || !is_array($bundle['assets'] ?? null)) throw new DomainException('Invalid legacy bundle.');
    ContentTransfer::catalog($bundle + ['source' => 'draft']);
    if (is_array($bundle['published'] ?? null)) ContentTransfer::catalog($bundle['published']);
    $listed = [];
    foreach ($bundle['assets'] as $asset) {
        if (!is_array($asset) || !is_string($asset['id'] ?? null) || !preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $asset['id'])) throw new DomainException('Invalid asset entry.');
        $path = $folder . '/art/' . $asset['id'];
        if (is_link($path) || ContentTransfer::image($path, $asset['id']) != $asset) throw new DomainException('Artwork manifest mismatch.');
        $listed[$asset['id']] = true;
    }
    foreach ([Catalog::decode(json_encode($bundle['draft'], JSON_THROW_ON_ERROR)), is_array($bundle['published'] ?? null) ? Catalog::decode(json_encode($bundle['published'], JSON_THROW_ON_ERROR)) : ['cards' => []]] as $catalog) {
        foreach ($catalog['cards'] as $card) {
            if (str_starts_with($card['art'], '/art.php?id=') && !isset($listed[substr($card['art'], 12)])) throw new DomainException('Missing required artwork manifest entry.');
        }
    }
}
echo "Legacy bundle $command completed. No accounts, credentials or player saves exported.\n";
