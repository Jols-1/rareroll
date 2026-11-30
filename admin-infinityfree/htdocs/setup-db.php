<?php
/**
 * Web-based database setup for InfinityFree.
 * Visit this page ONCE after uploading to create the tables.
 * Delete this file from InfinityFree after setup is complete.
 */
declare(strict_types=1);

require __DIR__ . '/src/bootstrap.php';

header('Content-Type: text/html; charset=utf-8');

echo '<!doctype html><html><head><meta charset="utf-8"><title>RareRoll DB Setup</title>';
echo '<style>body{font-family:sans-serif;max-width:600px;margin:40px auto;padding:20px;background:#f7f8f4;color:#26332e}';
echo '.ok{color:#2d6a3f;background:#e8f5e9;padding:12px;border-radius:6px;margin:8px 0}';
echo '.err{color:#a03d28;background:#fbe9e7;padding:12px;border-radius:6px;margin:8px 0}';
echo 'code{background:#eee;padding:2px 6px;border-radius:3px;font-size:13px}';
echo '</style></head><body>';
echo '<h1>RareRoll — Database Setup</h1>';

try {
    $db = database();
    echo '<div class="ok">✓ Connected to MySQL successfully.</div>';

    $db->exec('CREATE TABLE IF NOT EXISTS admins (
        id TINYINT PRIMARY KEY,
        username VARCHAR(80) NOT NULL UNIQUE,
        password_hash VARCHAR(255) NOT NULL
    ) ENGINE=InnoDB');
    echo '<div class="ok">✓ Table <code>admins</code> ready.</div>';

    $db->exec('CREATE TABLE IF NOT EXISTS catalog (
        id TINYINT PRIMARY KEY,
        draft LONGTEXT NOT NULL,
        revision INT NOT NULL DEFAULT 1,
        published LONGTEXT NULL,
        published_revision INT NOT NULL DEFAULT 0,
        published_at DATETIME NULL
    ) ENGINE=InnoDB');
    echo '<div class="ok">✓ Table <code>catalog</code> ready.</div>';

    $db->exec('CREATE TABLE IF NOT EXISTS login_attempts (
        address CHAR(64) PRIMARY KEY,
        attempts INT NOT NULL DEFAULT 0,
        window_start BIGINT NOT NULL
    ) ENGINE=InnoDB');
    echo '<div class="ok">✓ Table <code>login_attempts</code> ready.</div>';

    $query = $db->prepare('INSERT IGNORE INTO catalog (id, draft) VALUES (1, ?)');
    $query->execute([json_encode(Catalog::seed(), JSON_THROW_ON_ERROR)]);
    echo '<div class="ok">✓ Seed data inserted (existing data preserved).</div>';

    echo '<hr><p><strong>Setup complete!</strong> Your admin is ready.</p>';
    echo '<p>➜ <a href="/">Open RareRoll Studio</a></p>';
    echo '<p style="color:#a03d28;margin-top:20px"><strong>⚠ Security:</strong> Delete <code>setup-db.php</code> from your hosting after setup is done.</p>';

} catch (Throwable $e) {
    echo '<div class="err">✗ Error: ' . htmlspecialchars($e->getMessage(), ENT_QUOTES, 'UTF-8') . '</div>';
    echo '<p>Check your <code>config.local.php</code> database credentials.</p>';
}

echo '</body></html>';
