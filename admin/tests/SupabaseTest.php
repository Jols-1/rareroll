<?php

declare(strict_types=1);

use PHPUnit\Framework\TestCase;
require_once dirname(__DIR__) . '/src/Supabase.php';
require_once dirname(__DIR__) . '/src/Catalog.php';
require_once dirname(__DIR__) . '/src/ContentTransfer.php';
if (session_status() !== PHP_SESSION_ACTIVE) session_start();

final class SupabaseTest extends TestCase
{
    protected function setUp(): void { $_SESSION = []; }
    /** @param Closure $transport */
    private function client(Closure $transport): Supabase
    {
        return new Supabase(['supabase_url' => 'https://fixture.supabase.co', 'supabase_key' => 'sb_publishable_fixture'], $transport);
    }
    public function testAnonymousCannotReadAdmin(): void
    {
        $client = $this->client(static fn (): string => throw new LogicException('Must not make a network request.'));
        $this->expectException(BackendError::class);
        $this->expectExceptionMessage('Sign in to continue.');
        $client->rpc('rr_admin_draft');
    }
    public function testSharedHostPrecisionPreservesAuthoredOdds(): void
    {
        $previous = ini_set('serialize_precision', '100');
        try {
            $_SESSION['auth'] = ['access' => 'fixture-access', 'refresh' => 'fixture-refresh', 'expires' => time() + 1000];
            $client = $this->client(static function (string $method, string $path, ?string $body): string {
                TestCase::assertIsString($body);
                TestCase::assertMatchesRegularExpression('/"epic":0\\.9[,}]/', $body);
                TestCase::assertMatchesRegularExpression('/"legendary":0\\.1[,}]/', $body);
                TestCase::assertStringNotContainsString('0.9000000000', $body);
                return '9';
            });
            self::assertSame(9, $client->rpc('rr_admin_save', ['p_expected' => 8, 'p_catalog' => Catalog::seed()]));
        } finally {
            if ($previous !== false) ini_set('serialize_precision', $previous);
        }
    }
    public function testSignInMfaAndRoleUseBackendAuthority(): void
    {
        $seen = [];
        $client = $this->client(static function (string $method, string $path, ?string $body, ?string $token) use (&$seen): string {
            $seen[] = $path;
            if (str_contains($path, '/token?')) return json_encode(['access_token' => 'fixture-aal1', 'refresh_token' => 'fixture-refresh', 'expires_in' => 3600], JSON_THROW_ON_ERROR);
            if ($path === '/auth/v1/user') return '{"id":"fixture-user","email":"editor@example.invalid","factors":[{"id":"00000000-0000-0000-0000-000000000001","factor_type":"totp","status":"verified"}]}';
            if (str_ends_with($path, '/challenge')) return '{"id":"challenge-fixture"}';
            if (str_ends_with($path, '/verify')) return '{"access_token":"fixture-aal2","refresh_token":"fixture-refresh2","expires_in":3600}';
            if ($path === '/rest/v1/rpc/rr_admin_session') {
                TestCase::assertSame('fixture-aal2', $token);
                return '{"canPublish":false}';
            }
            throw new LogicException('Unexpected fixture request.');
        });
        $client->login('editor@example.invalid', 'fixture-password');
        $csrf = $_SESSION['csrf'];
        self::assertNull($client->factor()['qr']);
        $client->verify('123456');
        self::assertNotSame($csrf, $_SESSION['csrf']);
        self::assertSame(['email' => 'editor@example.invalid', 'canPublish' => false], $client->identity());
        self::assertContains('/auth/v1/user', $seen);
    }
    public function testTemporaryAliasRequiresVerifiedUuidAndDatabasePermission(): void
    {
        $id = '00000000-0000-0000-0000-000000000004';
        $seen = [];
        $client = new Supabase([
            'supabase_url' => 'https://fixture.supabase.co', 'supabase_key' => 'sb_publishable_fixture',
            'test_admin_email' => 'test@example.invalid', 'test_admin_uuid' => $id,
        ], static function (string $method, string $path, ?string $body) use (&$seen, $id): string {
            $seen[] = $path;
            if (str_contains($path, '/token?')) {
                self::assertIsString($body);
                self::assertSame('test@example.invalid', json_decode($body, true, 8, JSON_THROW_ON_ERROR)['email']);
                return '{"access_token":"fixture-aal1","refresh_token":"fixture-refresh","expires_in":3600}';
            }
            if ($path === '/auth/v1/user') return json_encode(['id' => $id, 'email' => 'test@example.invalid'], JSON_THROW_ON_ERROR);
            if ($path === '/rest/v1/rpc/rr_admin_invited') return '{"mfaRequired":false}';
            if ($path === '/rest/v1/rpc/rr_admin_session') return '{"canPublish":true}';
            throw new LogicException('Unexpected request, including MFA enrollment.');
        });
        self::assertTrue($client->loginAliasEnabled());
        $client->login('admin', 'fixture-password');
        $result = $client->loginStep();
        self::assertNull($result['mfa']);
        self::assertTrue($result['canPublish']);
        self::assertSame('test@example.invalid', $result['user']);
        self::assertNotContains('/auth/v1/factors', $seen);
        self::assertArrayNotHasKey('access_token', $result);
        self::assertArrayNotHasKey('refresh_token', $result);
    }
    public function testAliasUuidMismatchDiscardsSession(): void
    {
        $client = new Supabase([
            'supabase_url' => 'https://fixture.supabase.co', 'supabase_key' => 'sb_publishable_fixture',
            'test_admin_email' => 'test@example.invalid', 'test_admin_uuid' => '00000000-0000-0000-0000-000000000004',
        ], static fn (string $method, string $path): string => str_contains($path, '/token?')
            ? '{"access_token":"fixture-aal1","refresh_token":"fixture-refresh","expires_in":3600}'
            : '{"id":"00000000-0000-0000-0000-000000000001","email":"other@example.invalid"}');
        try {
            $client->login('admin', 'fixture-password');
            self::fail('The alias accepted a different Auth identity.');
        } catch (BackendError $error) {
            self::assertSame(401, $error->status);
            self::assertArrayNotHasKey('auth', $_SESSION);
        }
    }
    public function testMainAdministratorStillRequiresMfa(): void
    {
        $_SESSION['auth'] = ['access' => 'fixture-aal1', 'refresh' => 'fixture-refresh', 'expires' => time() + 1000];
        $_SESSION['csrf'] = 'fixture-csrf';
        $client = $this->client(static function (string $method, string $path): string {
            if ($path === '/rest/v1/rpc/rr_admin_invited') return '{"mfaRequired":true}';
            if ($path === '/auth/v1/user') return '{"id":"main-user","email":"main@example.invalid","factors":[{"id":"00000000-0000-0000-0000-000000000001","factor_type":"totp","status":"verified"}]}';
            throw new LogicException('Main administrator must complete MFA before role access.');
        });
        $result = $client->loginStep();
        self::assertIsArray($result['mfa']);
        self::assertArrayNotHasKey('user', $result);
    }
    public function testRefreshRotatesTokensWithoutBreakingCsrf(): void
    {
        $_SESSION = ['csrf' => 'fixture-csrf', 'auth' => ['access' => 'old', 'refresh' => 'fixture-refresh', 'expires' => time() - 1]];
        $client = $this->client(static fn (): string => '{"access_token":"new","refresh_token":"new-refresh","expires_in":3600}');
        self::assertSame('new', $client->token());
        self::assertSame('fixture-csrf', $_SESSION['csrf']);
        self::assertSame('new-refresh', $_SESSION['auth']['refresh']);
    }
    public function testExplicitRefreshAlsoRotatesAnUnexpiredSession(): void
    {
        $_SESSION = ['csrf' => 'fixture-csrf', 'auth' => ['access' => 'old', 'refresh' => 'fixture-refresh', 'expires' => time() + 1000]];
        $client = $this->client(static function (string $method, string $path): string {
            TestCase::assertSame('/auth/v1/token?grant_type=refresh_token', $path);
            return '{"access_token":"new","refresh_token":"rotated","expires_in":3600}';
        });
        self::assertSame('new', $client->refresh());
        self::assertSame('fixture-csrf', $_SESSION['csrf']);
        self::assertSame('rotated', $_SESSION['auth']['refresh']);
    }
    public function testMembershipRevocationIsNotCached(): void
    {
        $_SESSION['auth'] = ['access' => 'fixture-access', 'refresh' => 'fixture-refresh', 'expires' => time() + 1000];
        $client = $this->client(static function (string $method, string $path): string {
            if ($path === '/auth/v1/user') return '{"id":"fixture-user"}';
            throw new BackendError('Revoked', 403);
        });
        $this->expectException(BackendError::class);
        $client->identity();
    }
    public function testPrivilegedKeyAndNonHttpsHostAreRejected(): void
    {
        $this->expectException(RuntimeException::class);
        new Supabase(['supabase_url' => 'http://localhost', 'supabase_key' => 'sb_secret_fixture']);
    }
    public function testImportPreservesCatalogAndReportsChanges(): void
    {
        $seed = Catalog::seed();
        self::assertSame($seed, ContentTransfer::catalog(['format' => 'rareroll-legacy-v1', 'draft' => $seed]));
        self::assertSame([], ContentTransfer::summary($seed, $seed));
        $next = $seed; $next['cards'][0]['name'] = 'Revised';
        self::assertContains('cards: change pocket_sprout', ContentTransfer::summary($seed, $next));
    }
    public function testLegacyParitySourceIsSeparateFromWorkingDraft(): void
    {
        $published = Catalog::seed();
        $draft = $published; $draft['startingCoins'] = 99;
        $published['cards'][0]['art'] = '/art.php?id=' . str_repeat('b', 32) . '.png';
        $bundle = ['format' => 'rareroll-legacy-v1', 'draft' => $draft, 'published' => $published, 'publishedRevision' => 6];
        $parity = ContentTransfer::catalog($bundle);
        self::assertSame(30, $parity['startingCoins']);
        self::assertSame(6, $parity['_legacyVersion']);
        self::assertSame($published['cards'][0]['art'], $parity['cards'][0]['art']);
        self::assertSame(99, ContentTransfer::catalog($bundle + ['source' => 'draft'])['startingCoins']);
    }

    public function testInvalidImportRejected(): void
    {
        $this->expectException(DomainException::class);
        ContentTransfer::catalog(['catalog' => ['schemaVersion' => 99]]);
    }
    public function testArtworkValidationPreservesLegacyIdentityAndDigest(): void
    {
        $path = tempnam(sys_get_temp_dir(), 'rr-art-');
        self::assertIsString($path);
        try {
            file_put_contents($path, base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aN1cAAAAASUVORK5CYII='));
            $id = str_repeat('a', 32) . '.png';
            $image = ContentTransfer::image($path, $id);
            self::assertSame($id, $image['id']);
            self::assertSame(hash_file('sha256', $path), $image['sha256']);
            self::assertSame('image/png', $image['mime']);
            $this->expectException(DomainException::class);
            ContentTransfer::image($path, '../secret.png');
        } finally { unlink($path); }
    }
    public function testTransientRefreshFailureRetainsSessionForRetry(): void
    {
        $_SESSION['auth']=['access'=>'fixture-access','refresh'=>'fixture-refresh','expires'=>time()-1];
        $client = $this->client(static fn (): string => throw new BackendError('Unavailable',503));
        try { $client->token(); self::fail('Expected retryable failure.'); }
        catch (BackendError $e) { self::assertSame(503,$e->status); }
        self::assertSame('fixture-refresh',$_SESSION['auth']['refresh']);
    }

    public function testPostgrestSerializationErrorMapsToConflict(): void
    {
        try { Supabase::responseBody(500,'{"code":"40001","message":"Draft revision conflict"}'); self::fail('Expected conflict.'); }
        catch (BackendError $e) { self::assertSame(409,$e->status); }
    }

    public function testServerFailureDoesNotExposeRawResponse(): void
    {
        try { Supabase::responseBody(503,'<html>private backend details</html>'); self::fail('Expected unavailable error.'); }
        catch (BackendError $e) { self::assertSame(503,$e->status); self::assertStringNotContainsString('private backend',$e->getMessage()); }
    }

}
