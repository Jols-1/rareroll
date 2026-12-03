<?php

declare(strict_types=1);

$uri = $_SERVER['REQUEST_URI'] ?? '/';
if (!is_string($uri) || !in_array(parse_url($uri, PHP_URL_PATH), ['/', '/index.php'], true)) {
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
    <link rel="icon" href="/assets/favicon.svg" type="image/svg+xml">
    <link rel="stylesheet" href="/assets/admin.css">
    <script src="/assets/app.js?v=test-admin-1" type="module"></script>
</head>
<body>
    <a class="skip" href="#main">Skip to content</a>
    <div id="auth" class="auth-shell" hidden>
        <div class="auth-brand"><span class="brand-mark" aria-hidden="true">R</span> RareRoll <span>STUDIO</span></div>
        <section class="auth-card">
            <span class="eyebrow">YOUR GAME, YOUR RULES</span>
            <h1 id="auth-title">Welcome back.</h1>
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
        <p class="auth-foot">A little fine-tuning. A better next pack.</p>
    </div>
    <div id="shell" class="shell" hidden>
        <aside class="sidebar">
            <a href="#cards" class="brand"><span class="brand-mark" aria-hidden="true">R</span><span>RareRoll<small>GAME STUDIO</small></span></a>
            <div class="workspace"><span class="workspace-icon" aria-hidden="true">✦</span><div>RareRoll<small>Game configuration</small></div><span class="local-dot" aria-hidden="true"></span></div>
            <p class="nav-label">WORKSPACE</p>
            <nav aria-label="Administration">
                <a href="#cards" data-nav="cards"><span aria-hidden="true">▧</span>Card library <span id="nav-card-count" class="nav-count">0</span></a>
                <a href="#packs" data-nav="packs"><span aria-hidden="true">▣</span>Pack spawning</a>
                <a href="#rarities" data-nav="rarities"><span aria-hidden="true">◇</span>Rarities</a>
                <a href="#publish" data-nav="publish"><span aria-hidden="true">↗</span>Publish</a>
            </nav>
            <div class="sidebar-note"><span aria-hidden="true">◌</span><strong>Room to experiment.</strong><p>Changes stay in your draft until you publish them.</p></div>
            <div class="account"><span class="avatar" aria-hidden="true">A</span><div id="account-name">Administrator</div><button id="logout" aria-label="Sign out" title="Sign out">↪</button></div>
        </aside>
        <div class="workspace-main">
            <header class="topbar"><span>Workspace <span class="breadcrumb" aria-hidden="true">/</span> <strong id="breadcrumb">Card library</strong></span><span id="draft-status" class="status-pill">Draft</span></header>
            <main id="main" tabindex="-1">
                <div id="page"></div>
            </main>
            <footer class="workspace-footer"><span>RA R E / R O L L <span class="footer-separator">—</span> Small changes. Better discoveries.</span><span id="revision-label"></span></footer>
        </div>
    </div>
    <div id="loading" class="loading" role="status">Opening your workspace…</div>
    <div id="toast" class="toast" role="status" aria-live="polite" hidden></div>
    <dialog id="editor" aria-labelledby="editor-title">
        <form id="editor-form">
            <header class="dialog-head"><div><span class="eyebrow">DRAFT EDITOR</span><h2 id="editor-title">Edit card</h2></div><button type="button" class="icon-button" id="close-editor" aria-label="Close editor">×</button></header>
            <div id="editor-fields" class="dialog-body"></div>
            <div class="dialog-foot"><p id="editor-error" class="error" role="alert"></p><div class="dialog-actions"><button type="button" class="button" id="delete-record" hidden>Delete draft card</button><button type="button" class="button" id="cancel-editor">Cancel</button><button type="submit" class="button primary" id="save-editor">Save draft</button></div></div>
        </form>
    </dialog>
</body>
</html>
