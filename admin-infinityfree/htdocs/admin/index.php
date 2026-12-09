<?php

declare(strict_types=1);

$uri = $_SERVER['REQUEST_URI'] ?? '/';
if (!is_string($uri) || !in_array(parse_url($uri, PHP_URL_PATH), ['/admin/', '/admin/index.php'], true)) {
    http_response_code(404);
    header('Content-Type: text/plain; charset=utf-8');
    echo 'Not found.';
    exit;
}

header("Content-Security-Policy: default-src 'self'; img-src 'self' blob: data:; script-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'self'; form-action 'self'");
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: no-referrer');
header('Cache-Control: no-store');
?>
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="description" content="RareRoll administration. Manage cards, pack balance, and published game data.">
    <meta name="theme-color" content="#202b29">
    <title>RareRoll — Studio</title>
    <link rel="icon" href="/admin/assets/favicon.svg" type="image/svg+xml">
    <link rel="stylesheet" href="/admin/assets/admin.css"><link rel="stylesheet" href="/admin/assets/studio.css?v=phase12-5f">
    <script src="/admin/assets/app.js?v=phase12-5f" type="module"></script>
</head>
<body>
    <a class="skip" href="#main">Skip to content</a>
    <div id="auth" class="auth-shell" hidden>
        <div class="auth-brand"><span class="brand-mark" aria-hidden="true">R</span> RareRoll <span>STUDIO</span></div>
        <section class="auth-card">

            <h1 id="auth-title">Sign in</h1>
            <p id="auth-description">Sign in to manage your card collection and game balance.</p>
            <form id="auth-form">
                <label><span id="login-label">Username</span><input name="username" required minlength="3" maxlength="80" autocomplete="username" spellcheck="false" ></label>
                <label>Password<input name="password" type="password" required maxlength="72" autocomplete="current-password"></label>
                <p id="auth-error" class="error" role="alert" hidden></p>
                <button class="button primary" id="auth-submit">Sign in</button>
            </form>
            <form id="mfa-form" hidden>
                <p>Scan the QR code in your authenticator when shown, then enter its code.</p>
                <img id="mfa-qr" alt="Authenticator enrollment QR code" width="220" height="220" hidden>
                <label>Authenticator code<input name="code" inputmode="numeric" pattern="[0-9]{6}" maxlength="6" autocomplete="one-time-code" required></label>
                <p id="mfa-error" class="error" role="alert" hidden></p>
                <button class="button primary">Verify MFA</button>
                <button class="button" type="button" id="mfa-cancel">Cancel</button>
            </form>
        </section>

    </div>
    <div id="shell" class="shell" hidden>
        <aside class="sidebar">
            <a href="#dashboard" class="brand"><span class="brand-mark" aria-hidden="true">R</span><span>RareRoll<small>GAME STUDIO</small></span></a>

            <nav aria-label="Administration"></nav>
            <label class="mobile-navigation">Section<select id="mobile-navigation" aria-label="Admin section"></select></label>
            <div class="account"><span class="avatar" aria-hidden="true">A</span><div id="account-name">Administrator</div><button id="logout" aria-label="Sign out" title="Sign out">↪</button></div>
        </aside>
        <div class="workspace-main">
            <header class="topbar"><span><span id="breadcrumb" role="navigation" aria-label="Breadcrumb">Studio</span></span><div class="action-row"><span id="draft-status" class="status-pill">Draft</span><a class="button primary small" href="#publish">Review &amp; publish</a><button type="button" class="button small mobile-signout" data-action="sign-out">Sign out</button></div></header>
            <main id="main" tabindex="-1">
                <div id="conflict-notice" class="conflict-banner" role="alert" hidden>The shared draft changed. Keep a copy of unsaved edits before reloading. <button type="button" class="button" data-action="reload">Reload latest draft</button></div><div id="page"></div>
            </main>
            <footer class="workspace-footer"><span>RareRoll Studio</span><span id="revision-label"></span></footer>
        </div>
    </div>
    <div id="loading" class="loading" role="status">Opening your workspace…</div>
    <div id="toast" class="toast" role="status" aria-live="polite" hidden></div>
    <dialog id="editor" aria-labelledby="editor-title">
        <form id="editor-form">
            <header class="dialog-head"><div><h2 id="editor-title">Edit card</h2></div><button type="button" class="icon-button" id="close-editor" aria-label="Close editor">×</button></header>
            <div id="editor-fields" class="dialog-body"></div>
            <div class="dialog-foot"><span data-operation-status role="status" aria-live="polite"></span><p id="editor-error" class="error" role="alert" tabindex="-1"></p><div class="dialog-actions"><button type="button" class="button" id="delete-record" hidden>Delete draft card</button><button type="button" class="button" id="cancel-editor">Cancel</button><button type="submit" class="button primary" id="save-editor">Save draft</button></div></div>
        </form>
    </dialog>
</body>
</html>
