param([string]$MySQL = 'C:\xampp\mysql\bin', [switch]$Stop)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$local = Join-Path $root '.local'
$data = Join-Path $local 'mariadb'
$settings = Join-Path $local 'db-client.ini'
$envFile = Join-Path $root 'backend/.env'
$port = 3307
$client = Join-Path $MySQL 'mysql.exe'
if (!(Test-Path $client)) { throw "XAMPP MySQL tools not found at $MySQL" }
if (!(Test-Path "$local/php/php.exe")) { throw 'Run tools/setup-php.ps1 first' }

function New-LocalPassword {
    & "$local/php/php.exe" -r 'echo bin2hex(random_bytes(18));'
}
function Test-LocalDatabase {
    $path = & $client "--defaults-file=$settings" -N -s -e "SELECT @@datadir" 2>$null
    return $LASTEXITCODE -eq 0 -and $path -and ([IO.Path]::GetFullPath($path).TrimEnd('\') -eq $data)
}
if ($Stop) {
    if (!(Test-LocalDatabase)) { throw 'This project database is not running.' }
    & "$MySQL/mysqladmin.exe" "--defaults-file=$settings" shutdown
    return
}
if (!(Test-Path $settings)) {
    if ((Test-Path $data) -or (Test-Path $envFile)) { throw 'Existing data or .env found. Refusing to overwrite it.' }
    $dbRoot = New-LocalPassword
    $dbPass = New-LocalPassword
    $admin = New-LocalPassword
    @"
[client]
user=root
password=$dbRoot
host=127.0.0.1
port=$port
protocol=tcp
"@ | Set-Content -LiteralPath $settings -Encoding ascii
    $template = Get-Content "$root/backend/.env.example" -Raw
    $template = $template.Replace('DB_PASSWORD=', "DB_PASSWORD=$dbPass").Replace('DEMO_ADMIN_PASSWORD=', "DEMO_ADMIN_PASSWORD=$admin").Replace('DEMO_OTP=false','DEMO_OTP=true')
    $template | Set-Content -LiteralPath $envFile -Encoding ascii
    "Admin: admin@aafiatak.test", "Password: $admin", "Demo patient phone: 770000001 or 770000002" | Set-Content "$local/demo.txt" -Encoding ascii
    & "$MySQL/mysql_install_db.exe" "--datadir=$data" "--port=$port" "--password=$dbRoot" --silent
    if ($LASTEXITCODE -ne 0) { throw 'MariaDB initialization failed.' }
}
if (!(Test-LocalDatabase)) {
    if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) { throw 'Port 3307 is busy.' }
    $arguments = @('--no-defaults', "--datadir=""$data""", '--bind-address=127.0.0.1', "--port=$port", '--character-set-server=utf8mb4', '--collation-server=utf8mb4_unicode_ci', '--skip-name-resolve', '--console')
    $proc = Start-Process -FilePath "$MySQL/mysqld.exe" -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardError "$local/db-error.log" -RedirectStandardOutput "$local/db.log"
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 500
        if ($proc.HasExited) { throw 'Database failed to start. Check .local/db-error.log.' }
        if (Test-LocalDatabase) { break }
    }
    if (!(Test-LocalDatabase)) { throw 'Local MariaDB did not respond.' }
}
$dbPass = (Get-Content $envFile | Where-Object { $_ -match '^DB_PASSWORD=' }) -replace '^DB_PASSWORD=', ''
if ($dbPass -notmatch '^[a-f0-9]{36}$') { throw 'Unexpected local database password format.' }
@"
CREATE DATABASE IF NOT EXISTS aafiatak_local CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'aafiatak'@'127.0.0.1' IDENTIFIED BY '$dbPass';
GRANT ALL ON aafiatak_local.* TO 'aafiatak'@'127.0.0.1';
SELECT VERSION(), @@port;
"@ | & $client "--defaults-file=$settings"
if ($LASTEXITCODE -ne 0) { throw 'Local project database setup failed.' }
