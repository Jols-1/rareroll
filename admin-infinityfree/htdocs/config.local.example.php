<?php

declare(strict_types=1);

// ─── InfinityFree MySQL credentials ───
// Copy this file to config.local.php and fill in your own values.
// Find them in your InfinityFree control panel:
//   Databases → MySQL Databases
//
// Host:     e.g. sql123.infinityfree.com  (shown after creating the DB)
// DB name:  e.g. if_12345678_rareroll     (the full prefixed name)
// Username: e.g. if_12345678              (your hosting username)
// Password: (the password you set when creating the database)
return [
    'dsn' => 'mysql:host=YOUR_HOST_HERE;port=3306;dbname=YOUR_DB_NAME_HERE;charset=utf8mb4',
    'user' => 'YOUR_USERNAME_HERE',
    'password' => 'YOUR_PASSWORD_HERE',
    'secure_cookies' => false, // InfinityFree free tier uses HTTP
];
