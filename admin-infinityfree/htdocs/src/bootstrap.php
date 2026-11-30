<?php

declare(strict_types=1);

require_once __DIR__ . '/Catalog.php';
require_once __DIR__ . '/Store.php';

/** @return array{dsn: string, user: string, password: string, secure_cookies: bool} */
function config(): array
{
    $path = getenv('RAREROLL_CONFIG') ?: dirname(__DIR__) . '/config.local.php';
    if (!is_file($path)) {
        throw new RuntimeException('config.local.php is missing. Upload it to your htdocs root.');
    }
    return require $path;
}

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
        'cookie_samesite' => 'Strict',
    ]);
    if (!isset($_SESSION['csrf'])) {
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
    }
    if (is_int($_SESSION['last_seen'] ?? null) && time() - $_SESSION['last_seen'] > 3600) {
        unset($_SESSION['user']);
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
