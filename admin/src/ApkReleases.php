<?php

declare(strict_types=1);

/** Website-owned APK metadata. Catalogs and player data remain in Supabase. */
final class ApkReleases
{
    public function __construct(private readonly string $directory) {}

    /** @return array{revision:int,releases:list<array<string,mixed>>} */
    public function read(): array
    {
        $path = $this->directory . '/apk-releases.json';
        if (!is_file($path)) return ['revision' => 0, 'releases' => []];
        $raw = file_get_contents($path);
        if ($raw === false) throw new RuntimeException('Cannot read release registry.');
        $data = json_decode($raw, true, 32, JSON_THROW_ON_ERROR);
        if (!is_array($data) || !is_int($data['revision'] ?? null) || !is_array($data['releases'] ?? null) || !array_is_list($data['releases'])) throw new RuntimeException('Invalid release registry.');
        foreach ($data['releases'] as $entry) if (!is_array($entry) || !is_string($entry['id'] ?? null)) throw new RuntimeException('Invalid release entry.');
        return ['revision' => $data['revision'], 'releases' => $data['releases']];
    }

    /** @param array<string,mixed> $input
     * @return array<string,mixed> */
    public static function validate(array $input): array
    {
        $text = static function (string $key, int $limit) use ($input): string {
            $value = $input[$key] ?? null;
            if (!is_string($value) || trim($value) === '' || strlen($value) > $limit || preg_match('/[\x00-\x08\x0b\x0c\x0e-\x1f]/', $value)) throw new DomainException('Invalid ' . $key . '.');
            return trim($value);
        };
        $version = $text('version', 40);
        if (!preg_match('/^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$/D', $version)) throw new DomainException('Use a version such as 1.0.0.');
        $url = $text('url', 500);
        // Explicit immutable GitHub release assets only; no server-side URL fetching.
        if (!preg_match('~^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/releases/download/[A-Za-z0-9_.+-]+/[A-Za-z0-9_.+-]+\.apk$~D', $url)) throw new DomainException('Use an HTTPS GitHub release asset URL ending in .apk.');
        $sha = strtolower($text('sha256', 64));
        if (!preg_match('/^[a-f0-9]{64}$/D', $sha)) throw new DomainException('Enter the APK SHA-256 checksum.');
        $integers = [];
        foreach (['build' => 2100000000, 'bytes' => 500000000, 'minSdk' => 100] as $key => $max) {
            $value = $input[$key] ?? null;
            if (!is_int($value) || $value < 1 || $value > $max) throw new DomainException('Invalid ' . $key . '.');
            $integers[$key] = $value;
        }
        $package = $text('package', 150);
        if (!preg_match('/^[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+$/D', $package)) throw new DomainException('Invalid Android package ID.');
        $signing = $text('signing', 64);
        if (!in_array($signing, ['debug', 'release'], true)) throw new DomainException('Invalid signing type.');
        return ['version' => $version, ...$integers, 'url' => $url, 'sha256' => $sha, 'package' => $package, 'signing' => $signing, 'notes' => $text('notes', 8000)];
    }

    /** @param array<string,mixed> $input
     * @return array{revision:int,releases:list<array<string,mixed>>} */
    public function append(array $input, int $expected, string $actor): array
    {
        $entry = self::validate($input);
        return $this->change($expected, static function (array $data) use ($entry, $actor): array {
            foreach ($data['releases'] as $existing) if (($existing['build'] ?? null) === $entry['build']) throw new DomainException('This build number already exists. Release records are immutable.');
            $data['releases'][] = [...$entry, 'id' => bin2hex(random_bytes(12)), 'status' => 'candidate', 'createdAt' => gmdate('c'), 'createdBy' => $actor];
            return $data;
        });
    }

    /** @return array{revision:int,releases:list<array<string,mixed>>} */
    public function transition(string $id, string $status, int $expected, string $actor, bool $distributionEnabled): array
    {
        if (!in_array($status, ['published', 'withdrawn'], true)) throw new DomainException('Invalid release status.');
        if ($status === 'published' && !$distributionEnabled) throw new DomainException('Public APK distribution is disabled by the operator.');
        return $this->change($expected, static function (array $data) use ($id, $status, $actor): array {
            $found = false;
            foreach ($data['releases'] as &$entry) {
                if ($entry['id'] !== $id) continue;
                if ($status === 'published' && ($entry['signing'] ?? '') !== 'release') throw new DomainException('Debug-signed APKs cannot be distributed publicly.');
                $events = $entry['events'] ?? [];
                if (!is_array($events)) throw new RuntimeException('Invalid release events.');
                $events[] = ['status' => $status, 'at' => gmdate('c'), 'by' => $actor];
                $entry['events'] = $events;
                $entry['status'] = $status;
                $found = true;
            }
            unset($entry);
            if (!$found) throw new DomainException('Release not found.');
            return $data;
        });
    }

    /** @param Closure(array{revision:int,releases:list<array<string,mixed>>}):array{revision:int,releases:list<array<string,mixed>>} $operation
     * @return array{revision:int,releases:list<array<string,mixed>>} */
    private function change(int $expected, Closure $operation): array
    {
        if (!is_dir($this->directory) && !mkdir($this->directory, 0700, true) && !is_dir($this->directory)) throw new RuntimeException('Cannot create release storage.');
        $lock = fopen($this->directory . '/apk-releases.lock', 'c');
        if ($lock === false) throw new RuntimeException('Cannot lock release storage.');
        $temporary = null;
        try {
            if (!flock($lock, LOCK_EX)) throw new RuntimeException('Cannot lock release storage.');
            $data = $this->read();
            if ($expected !== $data['revision']) throw new LogicException('Release registry changed. Reload before saving.');
            $data = $operation($data);
            $data['revision']++;
            $temporary = tempnam($this->directory, 'apk-');
            if ($temporary === false) throw new RuntimeException('Cannot stage release registry.');
            $json = json_encode($data, JSON_THROW_ON_ERROR | JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES);
            if (file_put_contents($temporary, $json) !== strlen($json) || !rename($temporary, $this->directory . '/apk-releases.json')) throw new RuntimeException('Cannot commit release registry.');
            return $data;
        } finally {
            if (is_string($temporary) && is_file($temporary)) unlink($temporary);
            flock($lock, LOCK_UN);
            fclose($lock);
        }
    }
}
