<?php

declare(strict_types=1);

$client = supabase();
$store = new SupabaseStore($client);
$action = $_GET['action'] ?? 'session';
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($method === 'GET' && $action === 'session') {
    $role = null;
    if (isset($_SESSION['auth'])) {
        try { $role = $client->identity(); }
        catch (BackendError $e) {
            if ($e->status !== 403) throw $e;
            $client->rpc('rr_admin_invited');
            respond(['user' => null, 'csrf' => $_SESSION['csrf'], 'setup' => false, 'backend' => 'supabase', 'mfa' => $client->factor()]);
        }
    }
    respond(['user' => $role['email'] ?? null, 'csrf' => $_SESSION['csrf'], 'setup' => false, 'backend' => 'supabase', 'canPublish' => $role['canPublish'] ?? false, 'loginAlias' => $client->loginAliasEnabled()]);
}
if ($method === 'GET') {
    requireAdmin();
    if ($action === 'catalog') respond($store->read());
    if ($action === 'history') {
        $before = $_GET['before'] ?? null;
        if ($before !== null && (!is_string($before) || !ctype_digit($before))) respond(['error' => 'Invalid history cursor.'], 422);
        respond(['releases' => $store->history($before === null ? null : (int) $before)]);
    }
    if ($action === 'export') respond(['format' => 'rareroll-content-v1', 'draft' => $store->read()['catalog'], 'draftRevision' => $store->read()['revision'], 'published' => $client->rpc('rr_catalog_v1', [], false)]);
    respond(['error' => 'Unknown action.'], 404);
}
if ($method !== 'POST') respond(['error' => 'Method not allowed.'], 405);
requireCsrf();
$raw = file_get_contents('php://input', false, null, 0, 2000001);
if (!is_string($raw) || strlen($raw) > 2000000) respond(['error' => 'Request is too large.'], 413);
$input = json_decode($raw, true, 64, JSON_THROW_ON_ERROR);
if (!is_array($input)) respond(['error' => 'Expected an object.'], 422);
if ($action === 'login') {
    if (!is_string($input['username'] ?? null) || !is_string($input['password'] ?? null)) respond(['error' => 'Enter your invited email and password.'], 422);
    $client->login($input['username'], $input['password']);
    try { $step = $client->loginStep(); }
    catch (Throwable $error) { unset($_SESSION['auth'], $_SESSION['user']); throw $error; }
    respond($step);
}
if ($action === 'logout') {
    try { if (isset($_SESSION['auth'])) $client->json('POST', '/auth/v1/logout?scope=local', [], $client->token()); }
    finally { $_SESSION = []; session_destroy(); }
    respond(['ok' => true]);
}
if ($action === 'mfa') {
    if (!is_string($input['code'] ?? null)) respond(['error' => 'Enter an authenticator code.'], 422);
    $client->verify($input['code']);
    $role = $client->identity();
    $_SESSION['user'] = $role['email'];
    respond(['user' => $role['email'], 'canPublish' => $role['canPublish'], 'csrf' => $_SESSION['csrf']]);
}
if ($action === 'refresh') {
    requireAdmin();
    $client->refresh();
    $role = $client->identity();
    respond(['user' => $role['email'], 'canPublish' => $role['canPublish'], 'csrf' => $_SESSION['csrf']]);
}
requireAdmin();
if ($action === 'preview') {
    $catalog = ContentTransfer::catalog($input);
    $existing = $store->read();
    respond(['catalog' => $catalog, 'issues' => Catalog::errors($catalog, true, false), 'summary' => ContentTransfer::summary(is_array($existing['catalog']) ? $existing['catalog'] : null, $catalog), 'revision' => $existing['revision']]);
}
$revision = $input['revision'] ?? null;
if (!is_int($revision) || $revision < 0) respond(['error' => 'A draft revision is required.'], 422);
$current = $input['currentVersion'] ?? null;
if ($current !== null && (!is_int($current) || $current < 1)) respond(['error' => 'Invalid release version.'], 422);
if ($action === 'save') {
    if (!is_array($input['catalog'] ?? null)) respond(['error' => 'A catalog is required.'], 422);
    $store->save($input['catalog'], $revision);
} elseif ($action === 'publish') {
    $store->publish($revision, $current);
} elseif ($action === 'rollback') {
    if (!is_int($input['version'] ?? null) || $input['version'] < 1) respond(['error' => 'A release version is required.'], 422);
    $store->rollback($input['version'], $current);
} else respond(['error' => 'Unknown action.'], 404);
respond($store->read());
