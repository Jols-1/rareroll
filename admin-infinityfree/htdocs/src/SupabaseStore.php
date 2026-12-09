<?php

declare(strict_types=1);

final class SupabaseStore
{
    public function __construct(private readonly Supabase $client) {}

    /** @return array<string, mixed> */
    public function read(): array
    {
        $draft = $this->client->rpc('rr_admin_draft');
        $active = $this->client->rpc('rr_catalog_v1', [], false);
        if (!is_array($draft) || !is_int($draft['revision'] ?? null)) throw new RuntimeException('Invalid draft response.');
        try { $catalog = is_array($draft['catalog'] ?? null) ? Catalog::decode(json_encode($draft['catalog'], JSON_THROW_ON_ERROR)) : null; }
        catch (RuntimeException $e) { $catalog = null; }
        $published = is_array($active) && is_array($active['catalog'] ?? null) ? $active['catalog'] : null;
        // Metadata only: an old rollback may hide previously published definitions.
        // Without a complete, rollback-free history, retain the older draft guard too.
        $history = $this->history(null);
        $historyUncertain = count($history) >= 50;
        foreach ($history as $release) {
            if (!is_array($release) || !array_key_exists('restored_from', $release) || $release['restored_from'] !== null) $historyUncertain = true;
        }
        // Never silently seed the server with a fresh catalog; parity import must be explicit.
        $publishedCardIds = [];
        if (is_array($published['cards'] ?? null)) foreach ($published['cards'] as $card) {
            if (is_array($card) && is_string($card['id'] ?? null)) $publishedCardIds[] = $card['id'];
        }
        return ['catalog' => $catalog, 'publishedCardIds' => $publishedCardIds, 'publishedUpgrades' => is_array($published['upgrades'] ?? null) ? $published['upgrades'] : null, 'upgradeHistoryUncertain' => $historyUncertain, 'revision' => $draft['revision'], 'publishedRevision' => $draft['publishedRevision'] ?? null,
            'currentVersion' => is_array($active) ? ($active['version'] ?? null) : null,
            'publishedAt' => is_array($active) ? ($active['publishedAt'] ?? null) : null,
            'issues' => $catalog === null ? ['Import the verified legacy or bundled catalog first.'] : Catalog::errors($catalog, true, false),
            'summary' => ContentTransfer::summary($published, $catalog), 'needsImport' => $catalog === null];
    }

    /** @param array<mixed, mixed> $data */
    public function save(array $data, int $revision): void
    {
        $errors = Catalog::errors($data, false, false);
        if ($errors === []) {
            $baseline = $this->read();
            $previous = $baseline['publishedUpgrades'];
            $errors = UpgradeRules::compatibility($data, is_array($previous) ? ['upgrades' => $previous] : null);
            if ($errors === [] && $baseline['upgradeHistoryUncertain'] === true) {
                $draft = $baseline['catalog'];
                $errors = UpgradeRules::compatibility($data, is_array($draft) ? $draft : null);
                if ($errors !== []) $errors[] = 'Historical publication status is unverified after rollback or a truncated history window. Keep saved definitions and shop membership until complete publication provenance is available.';
            }
        }
        if ($errors !== []) throw new DomainException(implode("\n", $errors));
        $this->client->rpc('rr_admin_save', ['p_expected' => $revision, 'p_catalog' => StageRules::transport($data)]);
    }

    public function publish(int $revision, ?int $current): void
    {
        $this->client->rpc('rr_admin_release', ['p_expected_current' => $current, 'p_draft' => $revision, 'p_restore' => null]);
    }

    public function rollback(int $version, ?int $current): void
    {
        $this->client->rpc('rr_admin_release', ['p_expected_current' => $current, 'p_draft' => null, 'p_restore' => $version]);
    }

    /** @return list<mixed> */
    public function history(?int $before): array
    {
        $value = $this->client->rpc('rr_admin_history', ['p_before' => $before]);
        if (!is_array($value) || !array_is_list($value)) throw new RuntimeException('Invalid release history.');
        return $value;
    }
}
