<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli') exit(1);
$folder = $argv[1] ?? '';
if ($folder === '' || !is_dir($folder)) exit("Usage: php admin/bin/check-content-delivery.php PRIVATE_SNAPSHOT_DIRECTORY\n");
$snapshot = json_decode((string) file_get_contents($folder . '/supabase-snapshot.json'), true, 64, JSON_THROW_ON_ERROR);
if (!is_array($snapshot) || !is_array($snapshot['assets'] ?? null)) throw new RuntimeException('Verified snapshot required.');
$configuration = config();
new Supabase($configuration); // Existing origin/key restrictions, including privileged-key rejection.
if ($configuration['supabase_url'] !== 'https://bimbaptpquotgbrlooze.supabase.co') throw new RuntimeException('Development project only.');

/** @return array{status:int,body:string,headers:array<string,string>} */
function contentRequest(string $path, ?string $etag = null): array
{
    $configuration = config();
    $curl = curl_init($configuration['supabase_url'] . $path);
    if ($curl === false) throw new RuntimeException('HTTPS unavailable.');
    $headers = [];
    $requestHeaders = ['apikey: ' . $configuration['supabase_key'], 'Authorization: Bearer ' . $configuration['supabase_key']];
    if ($etag !== null) $requestHeaders[] = 'If-None-Match: ' . $etag;
    $body = '';
    curl_setopt_array($curl, [CURLOPT_FOLLOWLOCATION => false, CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 20,
        CURLOPT_SSL_VERIFYPEER => true, CURLOPT_SSL_VERIFYHOST => 2, CURLOPT_PROTOCOLS => CURLPROTO_HTTPS,
        CURLOPT_HTTPHEADER => $requestHeaders,
        CURLOPT_HEADERFUNCTION => static function ($handle, string $line) use (&$headers): int {
            $parts = explode(':', $line, 2);
            if (count($parts) === 2) $headers[strtolower(trim($parts[0]))] = trim($parts[1]);
            return strlen($line);
        },
        CURLOPT_WRITEFUNCTION => static function ($handle, string $chunk) use (&$body): int {
            if (strlen($body) + strlen($chunk) > 5242880) return 0;
            $body .= $chunk;
            return strlen($chunk);
        }]);
    $result = curl_exec($curl);
    $status = (int) curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
    curl_close($curl);
    if ($result === false || $status === 0) throw new RuntimeException('HTTPS retrieval failed; TLS verification retained.');
    return compact('status', 'body', 'headers');
}

$catalog = contentRequest('/rest/v1/rpc/rr_catalog_v1');
$release = json_decode($catalog['body'], true, 64, JSON_THROW_ON_ERROR);
if ($catalog['status'] !== 200 || !is_array($release) || ($release['version'] ?? null) !== $snapshot['active']) throw new RuntimeException('Active catalog differs from snapshot.');
file_put_contents($folder . '/native-catalog.json', $catalog['body']);
$report = ['client' => 'PHP cURL, no browser/cookies/admin JWT', 'tlsVerified' => true,
    'catalog' => ['status' => $catalog['status'], 'version' => $release['version'], 'contentType' => $catalog['headers']['content-type'] ?? null], 'assets' => []];
foreach ($snapshot['assets'] as $asset) {
    if (!is_array($asset) || !is_string($asset['id'] ?? null) || !preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $asset['id']) || !is_string($asset['sha256'] ?? null) || !preg_match('/^[a-f0-9]{64}$/D', $asset['sha256'])) throw new RuntimeException('Invalid asset snapshot.');
    $metadata = contentRequest('/rest/v1/rpc/rr_asset_v1?p_id=' . rawurlencode($asset['id']));
    $resolved = json_decode($metadata['body'], true, 64, JSON_THROW_ON_ERROR);
    $path = '/storage/v1/object/rr-art/' . $asset['id'] . '/' . $asset['sha256'];
    $download = contentRequest($path);
    $entry = ['id' => $asset['id'], 'released' => $asset['released'], 'metadataStatus' => $metadata['status'], 'downloadStatus' => $download['status']];
    if ($asset['released'] === true) {
        $valid = $metadata['status'] === 200 && is_array($resolved) && $resolved['path'] === $asset['id'] . '/' . $asset['sha256'] && $resolved['sha256'] === $asset['sha256'] && $resolved['bytes'] === $asset['bytes'] && $resolved['mime'] === $asset['mime'] && $download['status'] === 200 && strlen($download['body']) === $asset['bytes'] && hash('sha256', $download['body']) === $asset['sha256'] && ($download['headers']['content-type'] ?? null) === $asset['mime'];
        if (!$valid) throw new RuntimeException('Published asset integrity failed.');
        $entry['integrityVerified'] = true;
        $entry['cacheControl'] = $download['headers']['cache-control'] ?? null;
        $entry['etagPresent'] = isset($download['headers']['etag']);
        if (isset($download['headers']['etag'])) $entry['conditionalStatus'] = contentRequest($path, $download['headers']['etag'])['status'];
        file_put_contents($folder . '/' . $asset['id'], $download['body']);
    } else {
        $entry['privateDenied'] = $metadata['status'] === 200 && $resolved === null && in_array($download['status'], [400, 401, 403, 404], true);
        if (!$entry['privateDenied']) throw new RuntimeException('Unpublished artwork exposed or unexpected response.');
    }
    $report['assets'][] = $entry;
}
file_put_contents($folder . '/native-delivery.json', json_encode($report, JSON_THROW_ON_ERROR | JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES));
echo json_encode($report, JSON_THROW_ON_ERROR | JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
