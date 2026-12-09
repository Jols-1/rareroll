<?php

declare(strict_types=1);

final class Store
{
    public function __construct(private readonly PDO $db)
    {
    }

    /** @return array<string, mixed> */
    public function read(): array
    {
        $row = $this->row();
        $data = Catalog::decode($row['draft']);
        $published = $row['published'] === null ? null : Catalog::decode($row['published']);
        return ['catalog' => $data, 'publishedUpgrades' => is_array($published['upgrades'] ?? null) ? $published['upgrades'] : null, 'revision' => $row['revision'], 'publishedRevision' => $row['published_revision'], 'publishedAt' => $row['published_at'], 'issues' => Catalog::errors($data, true)];
    }

    /** @param array<mixed, mixed> $data */
    public function save(array $data, int $revision): void
    {
        $errors = Catalog::errors($data);
        if ($errors !== []) {
            throw new DomainException(implode("\n", $errors));
        }
        $existing = $this->row();
        if ($existing['revision'] !== $revision) {
            throw new LogicException('Another session changed this draft. Reload before editing again.');
        }
        $old = Catalog::decode($existing['draft']);
        $published = $existing['published'] === null ? null : Catalog::decode($existing['published']);
        $compatibility = UpgradeRules::compatibility($data, $published);
        if ($compatibility !== []) throw new DomainException(implode("\n", $compatibility));
        $next = Catalog::decode(json_encode(StageRules::transport($data), JSON_THROW_ON_ERROR));
        foreach (['cards', 'packs', 'rarities'] as $collection) {
            if (array_diff(array_column($old[$collection], 'id'), array_column($next[$collection], 'id')) !== []) {
                throw new DomainException('Existing IDs cannot be removed or renamed. Disable cards instead.');
            }
        }
        $query = $this->db->prepare('UPDATE catalog SET draft = ?, revision = revision + 1 WHERE id = 1 AND revision = ?');
        $query->execute([json_encode(StageRules::transport($data), JSON_THROW_ON_ERROR), $revision]);
        if ($query->rowCount() !== 1) {
            throw new LogicException('Another session changed this draft. Reload before editing again.');
        }
    }

    public function publish(int $revision): void
    {
        $this->db->beginTransaction();
        try {
            $row = $this->row(true);
            if ($row['revision'] !== $revision) {
                throw new LogicException('Draft changed. Reload before publishing.');
            }
            $candidate=Catalog::decode($row['draft']);
            $errors = [...Catalog::errors($candidate, true),...UpgradeRules::compatibility($candidate,$row['published']===null?null:Catalog::decode($row['published'])),...WorldRules::compatibility($candidate,$row['published']===null?null:Catalog::decode($row['published']))];
            if ($errors !== []) {
                throw new DomainException(implode("\n", $errors));
            }
            $this->db->exec('UPDATE catalog SET published = draft, published_revision = revision, published_at = UTC_TIMESTAMP() WHERE id = 1');
            $this->db->commit();
        } catch (Throwable $error) {
            $this->db->rollBack();
            throw $error;
        }
    }

    /** @return array{draft: string, revision: int, published: ?string, published_revision: int, published_at: ?string} */
    public function row(bool $lock = false): array
    {
        $query = $this->db->query('SELECT * FROM catalog WHERE id = 1' . ($lock ? ' FOR UPDATE' : ''));
        if ($query === false) {
            throw new RuntimeException('Cannot read catalog.');
        }
        $row = $query->fetch();
        if (!is_array($row) || !is_string($row['draft'] ?? null) || !is_int($row['revision'] ?? null) || !is_int($row['published_revision'] ?? null) || !(is_string($row['published'] ?? null) || ($row['published'] ?? null) === null) || !(is_string($row['published_at'] ?? null) || ($row['published_at'] ?? null) === null)) {
            throw new RuntimeException('Catalog is missing or corrupt. Run setup if needed.');
        }
        return ['draft' => $row['draft'], 'revision' => $row['revision'], 'published' => $row['published'] ?? null, 'published_revision' => $row['published_revision'], 'published_at' => $row['published_at'] ?? null];
    }
}
