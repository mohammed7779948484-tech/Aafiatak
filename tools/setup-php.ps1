$ErrorActionPreference = 'Stop'
$local = Join-Path (Split-Path $PSScriptRoot -Parent) '.local'
New-Item -ItemType Directory -Force -Path $local | Out-Null
function Save-CheckedDownload($url, $output, $sha) {
    if (!(Test-Path -LiteralPath $output)) {
        curl.exe -fsSL --retry 3 -o "$output.download" $url
        if ($LASTEXITCODE -ne 0) { throw "Download failed: $url" }
        if ((Get-FileHash "$output.download" -Algorithm SHA256).Hash -ne $sha) { throw "Checksum mismatch: $url" }
        Move-Item -LiteralPath "$output.download" -Destination $output
    }
    if ((Get-FileHash $output -Algorithm SHA256).Hash -ne $sha) { throw "Checksum mismatch: $output" }
}
$php = 'php-8.4.29-nts-Win32-vs17-x64.zip'
$sha = 'ed349675f2a8d34dd19867285465ee594e24157c4969c1fe7538366892f0eaa6'
try {
    Save-CheckedDownload "https://windows.php.net/downloads/releases/$php" "$local/$php" $sha
} catch {
    Save-CheckedDownload "https://windows.php.net/downloads/releases/archives/$php" "$local/$php" $sha
}
if (!(Test-Path "$local/php/php.exe")) {
    Expand-Archive -LiteralPath "$local/$php" -DestinationPath "$local/php"
}
Save-CheckedDownload 'https://getcomposer.org/download/2.11.4/composer.phar' "$local/composer.phar" '564e8ef1c09f08d3e3244b652e61379ee5153a8ea014debce0490ac9f81ec8de'
if (!(Test-Path "$local/cacert.pem")) {
    curl.exe -fsSL --retry 3 -o "$local/cacert.pem" https://curl.se/ca/cacert.pem
    if ($LASTEXITCODE -ne 0) { throw 'CA download failed' }
}
@"
extension_dir="$local/php/ext"
extension=curl
extension=fileinfo
extension=gd
extension=intl
extension=mbstring
extension=openssl
extension=pdo_mysql
extension=pdo_sqlite
extension=sqlite3
extension=sodium
extension=zip
curl.cainfo="$local/cacert.pem"
openssl.cafile="$local/cacert.pem"
memory_limit=512M
date.timezone=UTC
"@ | Set-Content "$local/php/php.ini" -Encoding ascii
'@php "%~dp0composer.phar" %*' | Set-Content "$local/composer.bat" -Encoding ascii
& "$local/php/php.exe" -v
& "$local/php/php.exe" "$local/composer.phar" --version
