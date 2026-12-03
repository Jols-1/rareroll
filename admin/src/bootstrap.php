<?php

declare(strict_types=1);

require_once __DIR__ . '/Catalog.php';
require_once __DIR__ . '/Store.php';
require_once __DIR__ . '/Supabase.php';
require_once __DIR__ . '/SupabaseStore.php';
require_once __DIR__ . '/ContentTransfer.php';
require_once __DIR__ . '/ApkReleases.php';

/** @return array{dsn:string,user:string,password:string,secure_cookies:bool,backend:string,supabase_url:string,supabase_key:string,test_admin_email:string,test_admin_uuid:string,apk_distribution_enabled:bool} */
function config(): array
{
    $explicit = getenv('RAREROLL_CONFIG');
    $path = $explicit ?: dirname(__DIR__, 2) . '/private/config.php';
    // Shared hosts may restrict PHP to htdocs. This fallback requires the
    // packaged private/.htaccess denial and an explicitly approved host layout.
    if (!$explicit && !is_file($path)) $path = dirname(__DIR__) . '/private/config.php';
    if (!$explicit && !is_file($path)) $path = dirname(__DIR__) . '/config.local.php';
    if (!is_file($path)) throw new RuntimeException('Private runtime configuration is missing.');
    $value = require $path;
    if (!is_array($value)) throw new RuntimeException('Invalid configuration.');
    $string = static function (string $key, string $default = '') use ($value): string {
        $item = $value[$key] ?? $default;
        if (!is_string($item)) throw new RuntimeException('Invalid private configuration field.');
        return $item;
    };
    return ['dsn' => $string('dsn'), 'user' => $string('user'), 'password' => $string('password'),
        'backend' => $string('backend', 'mysql'), 'supabase_url' => $string('supabase_url'), 'supabase_key' => $string('supabase_key'),
        'secure_cookies' => ($value['secure_cookies'] ?? true) !== false,
        'test_admin_email' => $string('test_admin_email'), 'test_admin_uuid' => $string('test_admin_uuid'),
        'apk_distribution_enabled' => ($value['apk_distribution_enabled'] ?? false) === true && $string('test_admin_uuid') === '' && $string('test_admin_email') === ''];
}

function hostedSetupEnabled(): bool { return false; } // No first-admin enrollment over HTTP.
function usesSupabase(): bool { return (config()['backend']) === 'supabase'; }
function supabase(): Supabase { return new Supabase(config()); }
function database(): PDO
{
    $config = config();
    return new PDO($config['dsn'], $config['user'], $config['password'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
}

function startSession(): void
{
    session_name('rareroll_admin');
    session_start([
        'use_strict_mode' => true,
        'cookie_httponly' => true,
        'cookie_secure' => config()['secure_cookies'],
        'use_only_cookies' => true,
        'cookie_samesite' => 'Strict',
    ]);
    if (!isset($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    if ((is_int($_SESSION['last_seen'] ?? null) && time() - $_SESSION['last_seen'] > 3600) || (is_int($_SESSION['auth_started'] ?? null) && time() - $_SESSION['auth_started'] > 28800)) {
        $_SESSION = ['csrf' => bin2hex(random_bytes(32))];
        session_regenerate_id(true);
    }
    $_SESSION['last_seen'] = time();
}

/** @param array<string, mixed> $data */
function respond(array $data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode($data, JSON_THROW_ON_ERROR | JSON_UNESCAPED_SLASHES);
    exit;
}

function requireAdmin(): void
{
    if (usesSupabase()) {
        $role = supabase()->identity(); // Recheck membership, MFA and Auth session each request.
        $_SESSION['user'] = $role['email'];
        return;
    }
    if (!isset($_SESSION['user'])) {
        respond(['error' => 'Sign in to continue.'], 401);
    }
}

function requireCsrf(): void
{
    $token = $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '';
    $expected = $_SESSION['csrf'] ?? null;
    if (!is_string($token) || !is_string($expected) || !hash_equals($expected, $token)) {
        respond(['error' => 'Your session changed. Reload the page and try again.'], 403);
    }
}
