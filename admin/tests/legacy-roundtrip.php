<?php

declare(strict_types=1);
require dirname(__DIR__) . '/src/bootstrap.php';
if (PHP_SAPI !== 'cli' || !str_contains(config()['dsn'], 'port=33379;dbname=rareroll_phase65;')) throw new RuntimeException('Only the disposable Phase 6.5 test DB is allowed.');
$seed = Catalog::seed();
$bytes = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aN1cAAAAASUVORK5CYII=');
if (!is_string($bytes)) throw new RuntimeException('Invalid test image.');
$id = substr(hash('sha256', $bytes), 0, 32) . '.png';
$folder = dirname(__DIR__) . '/storage/uploads';
if (!is_dir($folder)) mkdir($folder, 0700, true);
$path = $folder . '/' . $id;
if (file_exists($path)) throw new RuntimeException('Fixture path already exists; refusing to overwrite.');
file_put_contents($path, $bytes);
$seed['cards'][0]['art'] = '/art.php?id=' . $id;
$query = database()->prepare('UPDATE catalog SET draft=?,published=?,revision=7,published_revision=6,published_at=UTC_TIMESTAMP() WHERE id=1');
$json = json_encode($seed, JSON_THROW_ON_ERROR);
$query->execute([$json,$json]);
$account = database()->prepare('INSERT INTO admins(id,username,password_hash) VALUES(1,?,?)');
$account->execute(['fixtureadmin',password_hash('fixture-password-only',PASSWORD_DEFAULT)]);
echo "Disposable legacy catalog prepared with one uploaded image.\n";
