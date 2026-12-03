param([int]$Port = 8090)
$ErrorActionPreference = 'Stop'
$adminRoot = Split-Path $PSScriptRoot -Parent
$profilePath = Join-Path $adminRoot 'storage/config/supabase-development.php'
if (-not (Test-Path -LiteralPath $profilePath)) { throw 'Private development profile is missing.' }
$env:RAREROLL_CONFIG = $profilePath
$sessionPath = Join-Path $adminRoot 'storage/sessions/development'
New-Item -ItemType Directory -Path $sessionPath -Force | Out-Null
$phpExecutable = if (Test-Path 'C:/xampp/php/php.exe') { 'C:/xampp/php/php.exe' } else { 'php' }
# Loopback only; production secure cookies remain enabled in config.example.php.
& $phpExecutable -d upload_max_filesize=5M -d post_max_size=6M -d "session.save_path=$sessionPath" -d session.gc_maxlifetime=3600 -S "127.0.0.1:$Port" -t (Join-Path $adminRoot 'public')
