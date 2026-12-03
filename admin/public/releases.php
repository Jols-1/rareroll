<?php

declare(strict_types=1);

require dirname(__DIR__) . '/src/bootstrap.php';
header('X-Content-Type-Options: nosniff');
try {
    startSession();
    requireAdmin();
    $registry = new ApkReleases(dirname(__DIR__) . '/storage/releases');
    $enabled = config()['apk_distribution_enabled'];
    $method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
    if ($method === 'GET') respond([...$registry->read(), 'distributionEnabled' => $enabled]);
    if ($method !== 'POST') respond(['error' => 'Method not allowed.'], 405);
    requireCsrf();
    $actor = $_SESSION['user'] ?? null;
    if (!is_string($actor)) respond(['error' => 'Sign in to continue.'], 401);
    $raw = file_get_contents('php://input', false, null, 0, 20001);
    if (!is_string($raw) || strlen($raw) > 20000) respond(['error' => 'Request is too large.'], 413);
    $input = json_decode($raw, true, 32, JSON_THROW_ON_ERROR);
    if (!is_array($input) || !is_int($input['revision'] ?? null) || $input['revision'] < 0) respond(['error' => 'A release registry revision is required.'], 422);
    $action = $input['action'] ?? 'add';
    if ($action === 'add') $data = $registry->append($input, $input['revision'], $actor);
    elseif ($action === 'transition') {
        if (usesSupabase() && !supabase()->identity()['canPublish']) respond(['error' => 'Publisher permission required.'], 403);
        if (!is_string($input['id'] ?? null) || !is_string($input['status'] ?? null)) respond(['error' => 'Invalid release transition.'], 422);
        // SQL remains authoritative for the temporary account removal gate.
        if ($input['status'] === 'published' && usesSupabase()) {
            $membership = supabase()->rpc('rr_admin_invited');
            if (!is_array($membership) || ($membership['mfaRequired'] ?? true) !== true) respond(['error' => 'MFA is required for APK distribution.'], 403);
        }
        $data = $registry->transition($input['id'], $input['status'], $input['revision'], $actor, $enabled);
    } else respond(['error' => 'Unknown release action.'], 404);
    respond([...$data, 'distributionEnabled' => $enabled]);
} catch (BackendError $error) {
    respond(['error' => $error->getMessage()], $error->status);
} catch (DomainException | JsonException $error) {
    respond(['error' => $error->getMessage()], 422);
} catch (LogicException $error) {
    respond(['error' => $error->getMessage()], 409);
} catch (Throwable $error) {
    error_log('RareRoll release failure: ' . get_class($error));
    respond(['error' => 'Cannot access release registry. Check protected storage permissions.'], 500);
}
