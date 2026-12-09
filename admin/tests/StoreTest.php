<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;

require_once dirname(__DIR__) . '/src/bootstrap.php';

final class StoreTest extends TestCase
{
    private PDO $db;
    private Store $store;

    protected function setUp(): void
    {
        $this->db = database();
        // This connection-local table shadows the real table; no working data is changed.
        $this->db->exec('CREATE TEMPORARY TABLE catalog (
            id TINYINT PRIMARY KEY, draft LONGTEXT NOT NULL, revision INT NOT NULL DEFAULT 1,
            published LONGTEXT NULL, published_revision INT NOT NULL DEFAULT 0, published_at DATETIME NULL
        ) ENGINE=InnoDB');
        $query = $this->db->prepare('INSERT INTO catalog (id, draft) VALUES (1, ?)');
        $query->execute([json_encode(Catalog::seed(), JSON_THROW_ON_ERROR)]);
        $this->store = new Store($this->db);
    }

    public function testPublishingSnapshotDoesNotChangeWhenDraftChanges(): void
    {
        $this->store->publish(1);
        $data = Catalog::seed();
        $data['cards'][0]['name'] = 'Updated Sprout';
        $this->store->save($data, 1);
        $row = $this->store->read();
        self::assertSame(2, $row['revision']);
        self::assertSame(1, $row['publishedRevision']);
        self::assertSame('Updated Sprout', $row['catalog']['cards'][0]['name']);
        $published = json_decode($this->db->query('SELECT published FROM catalog')->fetchColumn(), true);
        self::assertSame('Pocket Sprout', $published['cards'][0]['name']);
    }

    public function testWorldPublicationKeepsPublishedIdsAndPreviousReleaseOnFailure(): void
    {
        $catalog=Catalog::seed();$catalog['worlds']=json_decode(file_get_contents(dirname(__DIR__,2).'/test/features/pack_opening/world_contract_fixture.json'),true,64,JSON_THROW_ON_ERROR);
        $this->store->save($catalog,1);$this->store->publish(2);
        array_pop($catalog['worlds']['worlds']);$this->store->save($catalog,2);
        try {$this->store->publish(3);self::fail('Published world removed.');}
        catch(DomainException $e){self::assertStringContainsString('Published world IDs',$e->getMessage());}
        self::assertSame(2,$this->store->read()['publishedRevision']);
    }

    public function testStaleSaveCannotOverwrite(): void
    {
        $this->store->save(Catalog::seed(), 1);
        $this->expectException(LogicException::class);
        $this->store->save(Catalog::seed(), 1);
    }

    public function testStalePublishCannotPublish(): void
    {
        $this->store->save(Catalog::seed(), 1);
        $this->expectException(LogicException::class);
        $this->store->publish(1);
    }

    public function testInvalidDraftCannotReplacePublishedSnapshot(): void
    {
        $this->store->publish(1);
        $data = Catalog::seed();
        $data['packs'][0]['odds']['common'] = 80;
        $this->store->save($data, 1);
        try {
            $this->store->publish(2);
            self::fail('Invalid odds were published.');
        } catch (DomainException) {
            self::assertSame(1, $this->store->read()['publishedRevision']);
            self::assertFalse($this->db->inTransaction());
        }
    }

    public function testInvalidInputIsNotSaved(): void
    {
        $this->expectException(DomainException::class);
        $this->store->save([], 1);
    }

    public function testExistingIdsCannotBeRemoved(): void
    {
        $data = Catalog::seed();
        array_pop($data['cards']);
        $this->expectException(DomainException::class);
        $this->store->save($data, 1);
    }
}
