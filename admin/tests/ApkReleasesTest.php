<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__) . '/src/ApkReleases.php';

final class ApkReleasesTest extends TestCase
{
    private string $directory;
    protected function setUp(): void { $this->directory = sys_get_temp_dir() . '/rr-apk-' . bin2hex(random_bytes(8)); }
    protected function tearDown(): void
    {
        foreach (['apk-releases.json', 'apk-releases.lock'] as $file) if (is_file($this->directory . '/' . $file)) unlink($this->directory . '/' . $file);
        if (is_dir($this->directory)) rmdir($this->directory);
    }
    /** @return array<string,mixed> */
    private function candidate(): array
    {
        return ['version' => '1.0.0', 'build' => 2, 'bytes' => 65000000, 'minSdk' => 24, 'package' => 'com.example.rareroll', 'signing' => 'release', 'url' => 'https://github.com/example/rareroll/releases/download/v1.0.0/app.apk', 'sha256' => str_repeat('a', 64), 'notes' => 'Free automatic spawning.'];
    }
    public function testCandidatePersistsWithoutPublishing(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append($this->candidate(), 0, 'publisher');
        self::assertSame(1, $saved['revision']);
        self::assertSame('candidate', $saved['releases'][0]['status']);
        self::assertSame($saved, (new ApkReleases($this->directory))->read());
    }
    public function testStaleWritePreservesHistory(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append($this->candidate(), 0, 'editor');
        try { $store->append([...$this->candidate(), 'build' => 3], 0, 'other'); self::fail('Accepted stale write'); }
        catch (LogicException) { self::assertSame($saved, $store->read()); }
    }
    public function testDuplicateBuildCannotRewriteRecord(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append($this->candidate(), 0, 'editor');
        try { $store->append([...$this->candidate(), 'notes' => 'Overwrite'], 1, 'editor'); self::fail('Replaced immutable build'); }
        catch (DomainException) { self::assertSame($saved, $store->read()); }
    }
    public function testDistributionGateFailsClosed(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append($this->candidate(), 0, 'editor');
        $this->expectException(DomainException::class);
        $store->transition($saved['releases'][0]['id'], 'published', 1, 'publisher', false);
    }
    public function testDebugApkCannotBePublished(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append([...$this->candidate(), 'signing' => 'debug'], 0, 'editor');
        $this->expectException(DomainException::class);
        $store->transition($saved['releases'][0]['id'], 'published', 1, 'publisher', true);
    }
    public function testPublishWithdrawalAndRepublishPreserveAudit(): void
    {
        $store = new ApkReleases($this->directory);
        $saved = $store->append($this->candidate(), 0, 'editor');
        $id = $saved['releases'][0]['id'];
        $store->transition($id, 'published', 1, 'publisher', true);
        $withdrawn = $store->transition($id, 'withdrawn', 2, 'publisher', false);
        self::assertSame('withdrawn', $withdrawn['releases'][0]['status']);
        $restored = $store->transition($id, 'published', 3, 'publisher', true);
        self::assertSame(['published', 'withdrawn', 'published'], array_column($restored['releases'][0]['events'], 'status'));
        self::assertSame($saved['releases'][0]['sha256'], $restored['releases'][0]['sha256']);
    }
    public function testRejectsUnsafeOrMutableUrlsAndMalformedMetadata(): void
    {
        foreach ([['url' => 'javascript:alert(1)'], ['url' => 'https://github.com/a/b/releases/latest/download/app.apk'], ['url' => 'https://github.com@evil.test/a.apk'], ['sha256' => 'bad'], ['build' => '2'], ['bytes' => -1], ['notes' => ''], ['package' => '../private']] as $bad) {
            try { ApkReleases::validate([...$this->candidate(), ...$bad]); self::fail('Accepted invalid metadata'); }
            catch (DomainException) { self::assertTrue(true); }
        }
    }
}
