# One-shot Windows helper: installs portable PHP 8.3 (if missing), sets up and tests the
# Laravel backend, then serves it on all network interfaces so a phone on the same Wi-Fi
# can reach it.
#
# Usage (from the backend folder):
#   powershell -ExecutionPolicy Bypass -File .\start-backend.ps1

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

$phpDir = 'D:\dev\php'
$phpZipUrl = 'https://windows.php.net/downloads/releases/php-8.3.37-nts-Win32-vs16-x64.zip'

if (-not (Get-Command php -ErrorAction SilentlyContinue)) {
    if (-not (Test-Path "$phpDir\php.exe")) {
        Write-Host "Installing portable PHP 8.3 into $phpDir ..." -ForegroundColor Cyan
        New-Item -ItemType Directory -Force $phpDir | Out-Null
        $zip = Join-Path $env:TEMP 'php83.zip'
        Invoke-WebRequest $phpZipUrl -OutFile $zip
        Expand-Archive $zip -DestinationPath $phpDir -Force
        Remove-Item $zip

        $ini = (Get-Content "$phpDir\php.ini-development") -replace '^;extension_dir = "ext"', 'extension_dir = "ext"'
        foreach ($e in 'curl', 'fileinfo', 'mbstring', 'openssl', 'pdo_sqlite', 'sqlite3', 'zip') {
            $ini = $ini -replace "^;extension=$e$", "extension=$e"
        }
        $ini | Set-Content -Encoding ascii "$phpDir\php.ini"

        # Persist for future terminals (user PATH only).
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        if ($userPath -notlike "*$phpDir*") {
            [Environment]::SetEnvironmentVariable('Path', "$phpDir;$userPath", 'User')
        }
    }
    # Make it available in this session too.
    $env:Path = "$phpDir;$env:Path"
}

php -v
if ($LASTEXITCODE -ne 0) { throw 'PHP is not working.' }

Write-Host "`nInstalling Composer packages ..." -ForegroundColor Cyan
composer install --no-interaction
if ($LASTEXITCODE -ne 0) { throw 'composer install failed.' }

Write-Host "`nCreating .env, database, migrating and seeding ..." -ForegroundColor Cyan
composer run setup --no-interaction
if ($LASTEXITCODE -ne 0) { throw 'setup failed.' }

Write-Host "`nRunning backend tests ..." -ForegroundColor Cyan
php artisan test
if ($LASTEXITCODE -ne 0) { throw 'Backend tests failed.' }

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254*' } |
    Select-Object -First 1).IPAddress
Write-Host "`nAPI on this PC : http://127.0.0.1:8000/api/employees" -ForegroundColor Green
Write-Host "API from phone : http://${ip}:8000/api/employees" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop.`n"

php artisan serve --host=0.0.0.0 --port=8000
