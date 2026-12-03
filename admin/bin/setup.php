<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';

if (PHP_SAPI !== 'cli') {
    exit(1);
}
$path = getenv('RAREROLL_CONFIG') ?: dirname(__DIR__) . '/config.local.php';
if (!is_file($path)) {
    throw new RuntimeException('Create private MySQL configuration before running legacy setup.');
}
$config = config();
if (!preg_match('/;dbname=([a-zA-Z0-9_]+)/', $config['dsn'], $match)) {
    throw new RuntimeException('The DSN needs a database name.');
}
$serverDsn = preg_replace('/;dbname=[a-zA-Z0-9_]+/', '', $config['dsn']);
if ($serverDsn === null) {
    throw new RuntimeException('Invalid database DSN.');
}
$server = new PDO($serverDsn, $config['user'], $config['password'], [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
$server->exec('CREATE DATABASE IF NOT EXISTS `' . $match[1] . '` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci');
$db = database();
$db->exec('CREATE TABLE IF NOT EXISTS admins (
    id TINYINT PRIMARY KEY,
    username VARCHAR(80) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL
) ENGINE=InnoDB');
$db->exec('CREATE TABLE IF NOT EXISTS catalog (
    id TINYINT PRIMARY KEY,
    draft LONGTEXT NOT NULL,
    revision INT NOT NULL DEFAULT 1,
    published LONGTEXT NULL,
    published_revision INT NOT NULL DEFAULT 0,
    published_at DATETIME NULL
) ENGINE=InnoDB');
$db->exec('CREATE TABLE IF NOT EXISTS login_attempts (
    address CHAR(64) PRIMARY KEY,
    attempts INT NOT NULL DEFAULT 0,
    window_start BIGINT NOT NULL
) ENGINE=InnoDB');
$query = $db->prepare('INSERT IGNORE INTO catalog (id, draft) VALUES (1, ?)');
$query->execute([json_encode(Catalog::seed(), JSON_THROW_ON_ERROR)]);
echo "Admin database ready. Existing data preserved.\nProvision legacy accounts privately; HTTP setup is disabled.\n";
