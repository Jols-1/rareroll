<?php

declare(strict_types=1);

final class BackendError extends RuntimeException
{
    public function __construct(string $message, public readonly int $status) { parent::__construct($message); }
}

/** HTTPS transport and server-owned Auth session. No privileged API key. */
final class Supabase
{
    private readonly string $url;
    private readonly string $key;
    private readonly string $aliasEmail;
    private readonly string $aliasUserId;
    /** @param array<string, mixed> $config */
    public function __construct(array $config, private readonly ?Closure $transport = null)
    {
        $this->url = rtrim(is_string($config['supabase_url'] ?? null) ? $config['supabase_url'] : '', '/');
        $this->key = is_string($config['supabase_key'] ?? null) ? $config['supabase_key'] : '';
        $this->aliasEmail = is_string($config['test_admin_email'] ?? null) ? $config['test_admin_email'] : '';
        $this->aliasUserId = is_string($config['test_admin_uuid'] ?? null) ? $config['test_admin_uuid'] : '';
        if (($this->aliasEmail !== '' || $this->aliasUserId !== '') &&
            (!filter_var($this->aliasEmail, FILTER_VALIDATE_EMAIL) || !preg_match('/^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/D', $this->aliasUserId))) {
            throw new RuntimeException('Configure both temporary administrator email and verified user UUID.');
        }
        if (!preg_match('~^https://[a-z0-9-]+\.supabase\.co$~D', $this->url) || $this->key === '' || str_starts_with($this->key, 'sb_secret_')) {
            throw new RuntimeException('Configure the Supabase HTTPS project URL and publishable key.');
        }
        // Reject legacy service-role JWTs as well as new secret keys.
        $parts = explode('.', $this->key);
        $claims = json_decode(base64_decode(strtr($parts[1] ?? '', '-_', '+/')) ?: '{}', true);
        if (is_array($claims) && ($claims['role'] ?? null) === 'service_role') throw new RuntimeException('Privileged keys are forbidden.');
        // Some shared hosts expand doubles into long binary residues. Preserve
        // the authored decimal JSON values used by exact SQL odds validation.
        if (ini_set('serialize_precision', '-1') === false) throw new RuntimeException('PHP must support round-trip JSON number serialization.');
    }

    /** @param array<string, mixed>|null $body */
    public function json(string $method, string $path, ?array $body = null, ?string $token = null): mixed
    {
        $raw = $this->send($method, $path, $body === null ? null : ($body === [] ? '{}' : json_encode($body, JSON_THROW_ON_ERROR)), $token);
        return $raw === '' ? null : json_decode($raw, true, 64, JSON_THROW_ON_ERROR);
    }

    public function send(string $method, string $path, ?string $body = null, ?string $token = null, string $mime = 'application/json'): string
    {
        if (!str_starts_with($path, '/') || str_contains($path, "\r") || str_contains($path, "\n")) throw new LogicException('Invalid backend path.');
        if ($this->transport !== null) return ($this->transport)($method, $path, $body, $token, $mime);
        $curl = curl_init($this->url . $path);
        if ($curl === false) throw new RuntimeException('HTTPS transport unavailable.');
        curl_setopt_array($curl, [CURLOPT_RETURNTRANSFER => true, CURLOPT_CUSTOMREQUEST => $method,
            CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 15, CURLOPT_FOLLOWLOCATION => false,
            CURLOPT_PROTOCOLS => CURLPROTO_HTTPS, CURLOPT_SSL_VERIFYPEER => true, CURLOPT_SSL_VERIFYHOST => 2,
            CURLOPT_HTTPHEADER => ['apikey: ' . $this->key, 'Authorization: Bearer ' . ($token ?? $this->key), 'Content-Type: ' . $mime, 'X-Upsert: false'],
        ]);
        if ($body !== null) curl_setopt($curl, CURLOPT_POSTFIELDS, $body);
        $raw = curl_exec($curl);
        $status = (int) curl_getinfo($curl, CURLINFO_RESPONSE_CODE);
        curl_close($curl);
        return self::responseBody($status, $raw);
    }

    /** Map PostgreSQL errors before generic 5xx handling (serialization conflicts use HTTP 500). */
    public static function responseBody(int $status, string|bool $raw): string
    {
        if (!is_string($raw) || $status === 0) throw new BackendError('Backend unavailable. Your draft has not been replaced locally. Retry after reconnecting.', 503);
        if ($status >= 400) {
            $error = json_decode($raw, true);
            $code = is_array($error) ? ($error['code'] ?? '') : '';
            $mapped = match (true) {
                $code === '40001' => 409, $code === '22023' || $code === '23514' => 422,
                $code === '42501' || $status === 403 => 403, $status === 401 => 401, $status === 429 => 429, $status >= 500 => 503, default => 422,
            };
            // Never echo backend details, tokens or connection errors into the browser/log.
            throw new BackendError(match ($mapped) {
                409 => 'Another session changed the draft or active release. Refresh before retrying.',
                401 => 'Sign in again.', 403 => 'An invited admin account and MFA are required for this action.',
                503 => 'Backend unavailable. Retry after reconnecting.',
                429 => 'Too many attempts. Please wait before retrying.', default => 'Backend rejected the request. Check configuration, artwork and permissions.',
            }, $mapped);
        }
        return $raw;
    }

    /** @param array<string, mixed> $args */
    public function rpc(string $name, array $args = [], bool $authenticated = true): mixed
    {
        if (!preg_match('/^rr_[a-z0-9_]+$/D', $name)) throw new LogicException('Unknown RPC.');
        // Empty RPC arguments must be an object, not a JSON array.
        return json_decode($this->send('POST', '/rest/v1/rpc/' . $name,
            $args === [] ? '{}' : json_encode($args, JSON_THROW_ON_ERROR), $authenticated ? $this->token() : null), true, 64, JSON_THROW_ON_ERROR);
    }

    /** @param array<mixed> $reply */
    public function accept(array $reply, bool $rotate = true): void
    {
        if (!is_string($reply['access_token'] ?? null) || !is_string($reply['refresh_token'] ?? null) || !is_int($reply['expires_in'] ?? null)) throw new BackendError('Invalid authentication response.', 503);
        $_SESSION['auth'] = ['access' => $reply['access_token'], 'refresh' => $reply['refresh_token'], 'expires' => time() + $reply['expires_in']];
        if ($rotate) {
            session_regenerate_id(true);
            $_SESSION['csrf'] = bin2hex(random_bytes(32));
        }
    }

    public function token(): string
    {
        $auth = $_SESSION['auth'] ?? null;
        if (!is_array($auth) || !is_string($auth['access'] ?? null) || !is_string($auth['refresh'] ?? null) || !is_int($auth['expires'] ?? null)) throw new BackendError('Sign in to continue.', 401);
        if ($auth['expires'] < time() + 45) return $this->refresh();
        return $auth['access'];
    }

    /** Rotate server-owned credentials without changing CSRF or returning tokens. */
    public function refresh(): string
    {
        $auth = $_SESSION['auth'] ?? null;
        if (!is_array($auth) || !is_string($auth['access'] ?? null) || !is_string($auth['refresh'] ?? null) || !is_int($auth['expires'] ?? null)) throw new BackendError('Sign in to continue.', 401);
        try {
            $reply = $this->json('POST', '/auth/v1/token?grant_type=refresh_token', ['refresh_token' => $auth['refresh']]);
            if (!is_array($reply)) throw new BackendError('Sign in again.', 401);
            $this->accept($reply, false);
        } catch (BackendError $e) {
            if (in_array($e->status, [401, 422], true)) unset($_SESSION['auth'], $_SESSION['user']);
            throw $e;
        }
        $current = $_SESSION['auth'];
        if (!is_array($current) || !is_string($current['access'] ?? null)) throw new BackendError('Sign in again.', 401);
        return $current['access'];
    }

    /** @return array{id:string,email:?string,factors:array<mixed>} */
    public function user(): array
    {
        $user = $this->json('GET', '/auth/v1/user', null, $this->token());
        if (!is_array($user) || !is_string($user['id'] ?? null)) throw new BackendError('Sign in again.', 401);
        return ['id' => $user['id'], 'email' => is_string($user['email'] ?? null) ? $user['email'] : null, 'factors' => is_array($user['factors'] ?? null) ? $user['factors'] : []];
    }

    /** @return array{email: string, canPublish: bool} */
    public function identity(): array
    {
        $user = $this->user(); // Auth validates the session; SQL owns membership and the UUID-scoped MFA rule.
        $role = $this->rpc('rr_admin_session');
        if (!is_array($role) || !is_bool($role['canPublish'] ?? null)) throw new BackendError('Admin membership required.', 403);
        return ['email' => $user['email'] ?? $user['id'], 'canPublish' => $role['canPublish']];
    }

    /** Password auth only. Operator invitations and membership provisioning are separate. */
    public function login(string $email, string $password): void
    {
        $email = trim($email);
        $usingAlias = $email === 'admin' && $this->loginAliasEnabled();
        if ($usingAlias) $email = $this->aliasEmail;
        if (!filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) > 4096) throw new BackendError('Enter your invited email and password.', 422);
        $reply = $this->json('POST', '/auth/v1/token?grant_type=password', compact('email', 'password'));
        if (!is_array($reply)) throw new BackendError('Sign in failed.', 401);
        unset($_SESSION['factor'], $_SESSION['factor_qr'], $_SESSION['user']);
        $_SESSION['auth_started'] = time();
        $this->accept($reply);
        if ($usingAlias) {
            try {
                if ($this->user()['id'] !== $this->aliasUserId) throw new BackendError('Sign in failed.', 401);
            } catch (Throwable $error) {
                unset($_SESSION['auth'], $_SESSION['user']);
                throw $error;
            }
        }
    }

    public function loginAliasEnabled(): bool { return $this->aliasEmail !== '' && $this->aliasUserId !== ''; }

    /** Server-owned login decision; the browser never chooses an MFA exemption.
     * @return array<string, mixed>
     */
    public function loginStep(): array
    {
        $member = $this->rpc('rr_admin_invited');
        if (is_array($member) && ($member['mfaRequired'] ?? true) === false) {
            $role = $this->identity(); // Recheck live UUID permission before entering the workspace.
            $_SESSION['user'] = $role['email'];
            return ['user' => $role['email'], 'canPublish' => $role['canPublish'], 'mfa' => null, 'csrf' => $_SESSION['csrf']];
        }
        return ['mfa' => $this->factor(), 'csrf' => $_SESSION['csrf']];
    }

    /** @return array{factor: string, qr: ?string} */
    public function factor(): array
    {
        $user = $this->user();
        foreach ($user['factors'] as $factor) {
            if (is_array($factor) && ($factor['factor_type'] ?? null) === 'totp' && ($factor['status'] ?? null) === 'verified' && is_string($factor['id'] ?? null)) {
                $_SESSION['factor'] = $factor['id'];
                return ['factor' => $factor['id'], 'qr' => null];
            }
        }
        // Reuse the pending factor within this session rather than enrolling on every retry.
        if (is_string($_SESSION['factor'] ?? null) && is_string($_SESSION['factor_qr'] ?? null)) return ['factor' => $_SESSION['factor'], 'qr' => $_SESSION['factor_qr']];
        $reply = $this->json('POST', '/auth/v1/factors', ['factor_type' => 'totp', 'friendly_name' => 'RareRoll admin'], $this->token());
        if (!is_array($reply) || !is_string($reply['id'] ?? null) || !is_array($reply['totp'] ?? null) || !is_string($reply['totp']['qr_code'] ?? null)) throw new BackendError('MFA enrollment unavailable.', 503);
        $_SESSION['factor'] = $reply['id'];
        // QR is returned as text, never inserted as executable SVG markup.
        $_SESSION['factor_qr'] = 'data:image/svg+xml;base64,' . base64_encode($reply['totp']['qr_code']);
        return ['factor' => $reply['id'], 'qr' => $_SESSION['factor_qr']];
    }

    public function verify(string $code): void
    {
        $id = $_SESSION['factor'] ?? null;
        if (!is_string($id) || !preg_match('/^[a-f0-9-]{36}$/D', $id) || !preg_match('/^\d{6}$/D', $code)) throw new BackendError('Enter the six-digit authenticator code.', 422);
        $challenge = $this->json('POST', '/auth/v1/factors/' . $id . '/challenge', [], $this->token());
        if (!is_array($challenge) || !is_string($challenge['id'] ?? null)) throw new BackendError('MFA challenge failed.', 503);
        $reply = $this->json('POST', '/auth/v1/factors/' . $id . '/verify', ['challenge_id' => $challenge['id'], 'code' => $code], $this->token());
        if (!is_array($reply)) throw new BackendError('MFA verification failed.', 401);
        $this->accept($reply);
        unset($_SESSION['factor_qr']);
    }
}
