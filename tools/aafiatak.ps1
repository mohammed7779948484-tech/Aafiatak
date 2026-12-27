param([switch]$Setup, [switch]$Build, [switch]$Test, [switch]$Stop, [switch]$Codes)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$local = Join-Path $root '.local'
$backend = Join-Path $root 'backend'
$env:Path = "$local/php;$local;" + $env:Path
$env:COMPOSER_HOME = "$local/composer-home"
$env:COMPOSER_CACHE_DIR = "$local/composer-cache"
$php = "$local/php/php.exe"
function Assert-Success($operation) {
    if ($LASTEXITCODE -ne 0) { throw "Failed: $operation" }
}
function Get-ClinicServer {
    if (Test-Path "$local/server.pid") {
        $server = Get-Process -Id (Get-Content "$local/server.pid") -ErrorAction SilentlyContinue
        if ($server -and $server.Path -eq [IO.Path]::GetFullPath($php) -and
            $server.CommandLine -match '127\.0\.0\.1:8000') { return $server }
    }
}

Push-Location $root
try {
    if ($Codes) {
        Get-ChildItem "$backend/storage/app/private/" -Filter "otp-*.txt" | ForEach-Object {
            if ($_.LastWriteTime -gt (Get-Date).AddMinutes(-3)) {
                Write-Host $_.BaseName (Get-Content -LiteralPath $_.FullName)
            }
        }
        return
    }
    if ($Setup) { & "$PSScriptRoot/setup-php.ps1" }
    if (!(Test-Path $php)) { throw 'Use -Setup on first run.' }
    if ($Stop) {
        $server = Get-ClinicServer
        if ($server) { Stop-Process -Id $server.Id }
        & "$PSScriptRoot/local-db.ps1" -Stop
        return
    }
    if ($Test) {
        Set-Location $backend
        & $php vendor/bin/pest
        Assert-Success 'Pest'
        Set-Location $root
        flutter test --no-pub
        Assert-Success 'Flutter tests'
        return
    }
    & "$PSScriptRoot/local-db.ps1"
    Set-Location $backend
    if ($Setup) {
        composer install --no-interaction --prefer-dist
        Assert-Success 'Composer'
        if (Select-String -Quiet -Path .env -Pattern '^APP_KEY=$') {
            & $php artisan key:generate
            Assert-Success 'Laravel app key'
        }
    }
    & $php artisan migrate --no-interaction
    Assert-Success 'Migrations'
    & $php artisan db:seed --no-interaction
    Assert-Success 'Seeding'
    Set-Location $root
    if ($Setup -or $Build -or !(Test-Path "$backend/public/patient/main.dart.js")) {
        if ($Setup) {
            flutter pub get
            Assert-Success 'Flutter dependencies'
        }
        flutter build web --no-pub --no-web-resources-cdn --no-wasm-dry-run --base-href /patient/ --output "$backend/public/patient"
        Assert-Success 'Flutter web build'
    }
    if (!(Get-ClinicServer)) {
        if (Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue) { throw 'Port 8000 is busy.' }
        $arguments = @('-S', '127.0.0.1:8000', '../vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php')
        $server = Start-Process -FilePath $php -WorkingDirectory "$backend/public" -WindowStyle Hidden -ArgumentList $arguments -PassThru -RedirectStandardOutput "$local/php-stdout.log" -RedirectStandardError "$local/php-stderr.log"
        $server.Id | Set-Content "$local/server.pid"
        Start-Sleep -Milliseconds 600
    }
    $health = Invoke-RestMethod 'http://127.0.0.1:8000/api/v1/offerings'
    Write-Host "Patient: http://127.0.0.1:8000/patient/ ($($health.data.Count) services)"
    Write-Host "Admin:   http://127.0.0.1:8000/admin"
    Write-Host 'Local accounts: .local/demo.txt  |  OTP: .\tools\aafiatak.ps1 -Codes'
} finally {
    Pop-Location
}
