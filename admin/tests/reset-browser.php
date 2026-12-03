<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';

// Reset only this project's dedicated test database, never the working catalog.
if (PHP_SAPI !== 'cli' || !str_contains(config()['dsn'], ';dbname=rareroll_admin_test;')) {
    throw new RuntimeException('Set RAREROLL_CONFIG to the dedicated test config first.');
}
$db = database();
$db->exec('DELETE FROM admins');
$db->exec('DELETE FROM login_attempts');
$admin = $db->prepare('INSERT INTO admins(id,username,password_hash) VALUES(1,?,?)');
$admin->execute(['test_admin',password_hash('LocalTest-Only-42!',PASSWORD_DEFAULT)]);
$query = $db->prepare('UPDATE catalog SET draft = ?, revision = 1, published = NULL, published_revision = 0, published_at = NULL WHERE id = 1');
$query->execute([json_encode(Catalog::seed(), JSON_THROW_ON_ERROR)]);
echo "Dedicated browser-test database reset.\n";
