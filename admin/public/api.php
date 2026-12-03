<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';

header('X-Content-Type-Options: nosniff');
try {
    startSession();
    $action = $_GET['action'] ?? 'session';
    if ($action === 'setup') respond(['error' => 'Web setup is disabled. Provision accounts privately.'], 403);
    if (usesSupabase()) { require dirname(__DIR__) . '/src/supabase_api.php'; exit; }
    $db = database();
    $store = new Store($db);
    $action = $_GET['action'] ?? 'session';
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if ($method === 'GET' && $action === 'session') {
        $count = $db->query('SELECT COUNT(*) FROM admins');
        if ($count === false) {
            throw new RuntimeException('Cannot read admin account.');
        }
        $setup = false;
        respond(['user' => $_SESSION['user'] ?? null, 'csrf' => $_SESSION['csrf'], 'setup' => $setup, 'backend' => 'mysql', 'canPublish' => true]);
    }
    if ($method === 'GET' && $action === 'catalog') {
        requireAdmin();
        respond($store->read());
    }
    if ($method !== 'POST') {
        respond(['error' => 'Method not allowed.'], 405);
    }
    requireCsrf();
    $length = $_SERVER['CONTENT_LENGTH'] ?? '0';
    if (is_string($length) && (int) $length > 2000000) {
        respond(['error' => 'Catalog is too large.'], 413);
    }
    $input = json_decode(file_get_contents('php://input') ?: '{}', true, 64, JSON_THROW_ON_ERROR);
    if (!is_array($input)) {
        respond(['error' => 'Expected an object.'], 422);
    }
    if ($action === 'login' || $action === 'setup') {
        $username = $input['username'] ?? '';
        $password = $input['password'] ?? '';
        if (!is_string($username) || !is_string($password) || !preg_match('/^[a-zA-Z0-9_.-]{3,80}$/D', $username) || strlen($password) > 72) {
            respond(['error' => 'Use a 3–80 character username (letters, numbers, dots, underscores, dashes) and a password of at most 72 bytes.'], 422);
        }
        if ($action === 'setup') {
            if (!in_array($_SERVER['REMOTE_ADDR'] ?? '', ['127.0.0.1', '::1'], true)) {
                respond(['error' => 'Create the first account from this computer.'], 403);
            }
            if (strlen($password) < 12) {
                respond(['error' => 'Choose a password with at least 12 characters.'], 422);
            }
            $query = $db->prepare('INSERT IGNORE INTO admins (id, username, password_hash) VALUES (1, ?, ?)');
            $query->execute([$username, password_hash($password, PASSWORD_DEFAULT)]);
            if ($query->rowCount() !== 1) {
                respond(['error' => 'An account already exists. Sign in instead.'], 409);
            }
        } else {
            $remoteAddress = $_SERVER['REMOTE_ADDR'] ?? '';
            $address = hash('sha256', is_string($remoteAddress) ? $remoteAddress : '');
            $now = time();
            $query = $db->prepare('INSERT INTO login_attempts (address, attempts, window_start) VALUES (?, 1, ?) ON DUPLICATE KEY UPDATE attempts = IF(window_start < ?, 1, attempts + 1), window_start = IF(window_start < ?, ?, window_start)');
            $query->execute([$address, $now, $now - 900, $now - 900, $now]);
            $query = $db->prepare('SELECT attempts FROM login_attempts WHERE address = ?');
            $query->execute([$address]);
            if ((int) $query->fetchColumn() > 10) {
                respond(['error' => 'Too many attempts. Try again in 15 minutes.'], 429);
            }
            $query = $db->prepare('SELECT password_hash FROM admins WHERE username = ?');
            $query->execute([$username]);
            $hash = $query->fetchColumn();
            if (!is_string($hash) || !password_verify($password, $hash)) {
                respond(['error' => 'Username or password is incorrect.'], 401);
            }
            $query = $db->prepare('DELETE FROM login_attempts WHERE address = ?');
            $query->execute([$address]);
        }
        session_regenerate_id(true);
        $_SESSION['auth_started'] = time();
        $_SESSION['user'] = $username;
        $_SESSION['csrf'] = bin2hex(random_bytes(32));
        respond(['user' => $username, 'csrf' => $_SESSION['csrf']]);
    }
    requireAdmin();
    if ($action === 'logout') {
        $_SESSION = [];
        session_destroy();
        respond(['ok' => true]);
    }
    if (!is_int($input['revision'] ?? null)) {
        respond(['error' => 'A draft revision is required.'], 422);
    }
    if ($action === 'save') {
        if (!is_array($input['catalog'] ?? null)) {
            respond(['error' => 'A catalog is required.'], 422);
        }
        $store->save($input['catalog'], $input['revision']);
    } elseif ($action === 'publish') {
        $store->publish($input['revision']);
    } else {
        respond(['error' => 'Unknown action.'], 404);
    }
    respond($store->read());
} catch (BackendError $error) {
    respond(['error' => $error->getMessage(), 'csrf' => $_SESSION['csrf'] ?? null], $error->status);
} catch (DomainException | JsonException $error) {
    respond(['error' => $error->getMessage()], 422);
} catch (LogicException $error) {
    respond(['error' => $error->getMessage()], 409);
} catch (Throwable $error) {
    error_log('RareRoll API failure: ' . get_class($error));
    respond(['error' => 'The server could not complete this request. Check the private configuration and backend connection.'], 500);
}
