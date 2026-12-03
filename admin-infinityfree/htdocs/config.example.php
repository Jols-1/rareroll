<?php

declare(strict_types=1);

// Copy OUTSIDE htdocs as private/config.php, or point RAREROLL_CONFIG at it.
// Approved InfinityFree exception: htdocs/private/config.php, only after
// verifying the packaged Apache denial. Prefer outside htdocs on other hosts.
// Never commit the runtime copy. No service-role/secret key is needed.
return [
    'backend' => 'supabase', // 'mysql' retains the legacy repository.
    'supabase_url' => 'https://YOUR_PROJECT.supabase.co',
    'supabase_key' => 'YOUR_PUBLISHABLE_KEY',
    'secure_cookies' => true, // false only for HTTP loopback development.
    // Enable only after explicit APK approval and temporary admin removal.
    'apk_distribution_enabled' => false,
    // Optional temporary "admin" login alias; both values must be configured.
    // SQL membership, keyed by this verified UUID, owns the MFA exemption.
    'test_admin_email' => '',
    'test_admin_uuid' => '',
    'dsn' => 'mysql:host=localhost;dbname=rareroll;charset=utf8mb4',
    'user' => 'YOUR_DATABASE_USER',
    'password' => 'REPLACE_PRIVATELY',
];
