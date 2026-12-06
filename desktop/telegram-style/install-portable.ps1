param([switch]$Source)

$ErrorActionPreference = 'Stop'
$directory = Join-Path (Split-Path $PSScriptRoot) 'out/telegram-official'
$null = New-Item -ItemType Directory -Force -Path $directory
$release = 'https://github.com/telegramdesktop/tdesktop/releases/download/v7.5.1'

if ($Source) {
    $name = 'tdesktop-7.5.1-full.tar.gz'
    $expected = 'deb041a4f4c7cbec5086699a451b80aef55ce11d68f031c0ddd2c5bb51d7700b'
} else {
    $name = 'td-portable-win-x64-7.5.1.zip'
    $expected = '2d8ff4aa4f798beec6999daf41e1220b4fee3e824ac18b767dc5401cdb5d820e'
}

$archive = Join-Path $directory $name
if (!(Test-Path -LiteralPath $archive)) {
    curl.exe --fail --location --connect-timeout 15 --output "$archive.part" "$release/$name"
    if ($LASTEXITCODE -ne 0) { throw 'Telegram Desktop download failed.' }
    if ((Get-FileHash -LiteralPath "$archive.part" -Algorithm SHA256).Hash -ne $expected) {
        throw 'Downloaded archive failed SHA-256 verification.'
    }
    Move-Item -LiteralPath "$archive.part" -Destination $archive
}
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $expected) {
    throw 'Existing archive failed SHA-256 verification.'
}

if ($Source) {
    Write-Output $archive
    return
}

$existing = Get-ChildItem -LiteralPath $directory -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName 'Telegram.exe')
} | Select-Object -First 1
if ($existing) {
    Write-Output (Join-Path $existing.FullName 'Telegram.exe')
    return
}

$staging = Join-Path $directory ('extract-' + [Guid]::NewGuid().ToString('N'))
Expand-Archive -LiteralPath $archive -DestinationPath $staging
$exe = Get-ChildItem -LiteralPath $staging -File -Recurse -Filter Telegram.exe | Select-Object -First 1
if (!$exe) { throw 'The verified portable archive does not contain Telegram.exe.' }
$app = Join-Path $directory 'Telegram'
Move-Item -LiteralPath $exe.Directory.FullName -Destination $app
Write-Output (Join-Path $app 'Telegram.exe')
