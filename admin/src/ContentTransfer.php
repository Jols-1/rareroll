<?php

declare(strict_types=1);

final class ContentTransfer
{
    /**
     * @param array<mixed>|null $old
     * @param array<mixed>|null $next
     * @return list<string>
     */
    public static function summary(?array $old, ?array $next): array
    {
        if ($next === null) return ['No draft imported.'];
        $changes = [];
        if (($old['worlds']??null)!=($next['worlds']??null)) $changes[]='World thresholds, pools, artwork or multipliers changed.';
        if (($old['prestige'] ?? null) != ($next['prestige'] ?? null)) $changes[] = 'Prestige requirements and future rewards changed; earned bonuses remain.';
        if (($old['stages'] ?? null) != ($next['stages'] ?? null)) $changes[] = 'Stage progression rules changed.';
        if (($old['upgrades'] ?? null) != ($next['upgrades'] ?? null)) $changes[] = 'Upgrade shop rules changed; unlocked offers retain their saved contracts.';
        if (($old['startingCoins'] ?? null) !== ($next['startingCoins'] ?? null)) $changes[] = 'Starting coins changed.';
        foreach (['rarities', 'packs', 'cards'] as $type) {
            $previous = []; $current = [];
            foreach (is_array($old[$type] ?? null) ? $old[$type] : [] as $entry) {
                if (is_array($entry) && is_string($entry['id'] ?? null)) $previous[$entry['id']] = $entry;
            }
            foreach (is_array($next[$type] ?? null) ? $next[$type] : [] as $entry) {
                if (is_array($entry) && is_string($entry['id'] ?? null)) $current[$entry['id']] = $entry;
            }
            foreach ($current as $id => $entry) {
                if (!isset($previous[$id])) $changes[] = "$type: add $id";
                elseif ($previous[$id] != $entry) $changes[] = "$type: change $id";
            }
            foreach (array_diff_key($previous, $current) as $id => $_) $changes[] = "$type: remove $id (publication may reject this)";
        }
        return $changes;
    }

    /**
     * @param array<mixed> $input
     * @return array<mixed>
     */
    public static function catalog(array $input): array
    {
        $source = $input['source'] ?? (isset($input['published']) ? 'published' : 'draft');
        if (!in_array($source, ['published', 'draft'], true)) throw new DomainException('Select a published or draft import source.');
        $value = $input['catalog'] ?? ($source === 'published' ? ($input['published'] ?? null) : ($input['draft'] ?? $input));
        if (is_array($value) && is_array($value['catalog'] ?? null)) $value = $value['catalog'];
        if (is_array($value) && ($input['format'] ?? null) === 'rareroll-legacy-v1' && $source === 'published' && is_int($input['publishedRevision'] ?? null)) $value['_legacyVersion'] = $input['publishedRevision'];
        if (!is_array($value)) throw new DomainException('Import must contain a catalog object.');
        $errors = Catalog::errors($value, false, false);
        if ($errors !== []) throw new DomainException(implode("\n", $errors));
        return Catalog::decode(json_encode($value, JSON_THROW_ON_ERROR));
    }

    /** @return array{id: string, mime: string, bytes: int, sha256: string} */
    public static function image(string $path, ?string $legacyId = null): array
    {
        $bytes = filesize($path);
        $info = @getimagesize($path);
        $mime = (new finfo(FILEINFO_MIME_TYPE))->file($path);
        $extensions = ['image/png' => 'png', 'image/jpeg' => 'jpg', 'image/webp' => 'webp'];
        if (!is_int($bytes) || $bytes < 1 || $bytes > 5242880 || $info === false || !is_string($mime) || !isset($extensions[$mime]) || $info['mime'] !== $mime || min($info[0], $info[1]) < 1 || max($info[0], $info[1]) > 4096) throw new DomainException('Invalid artwork: use PNG, JPEG or WebP up to 5 MB and 4096 pixels.');
        $sha256 = hash_file('sha256', $path);
        if (!is_string($sha256)) throw new RuntimeException('Cannot hash artwork.');
        $id = $legacyId ?? substr($sha256, 0, 32) . '.' . $extensions[$mime];
        if (!preg_match('/^[a-f0-9]{32}\.(png|jpg|webp)$/D', $id) || pathinfo($id, PATHINFO_EXTENSION) !== $extensions[$mime]) throw new DomainException('Invalid legacy artwork identity.');
        return compact('id', 'mime', 'bytes', 'sha256');
    }

    /** @param array{id: string, mime: string, bytes: int, sha256: string} $image */
    public static function stage(Supabase $client, string $path, array $image): void
    {
        $object = $image['id'] . '/' . $image['sha256'];
        // Register immutable intent before upload; SQL checks the object exists before publication.
        $exists = $client->rpc('rr_admin_asset', ['p_id' => $image['id'], 'p_sha256' => $image['sha256'], 'p_bytes' => $image['bytes'], 'p_mime' => $image['mime']]);
        if ($exists !== true) {
            $raw = file_get_contents($path);
            if (!is_string($raw)) throw new RuntimeException('Cannot read artwork.');
            $client->send('POST', '/storage/v1/object/rr-art/' . $object, $raw, $client->token(), $image['mime']);
        }
    }
}
