$ErrorActionPreference = 'Stop'

$out = Join-Path $PSScriptRoot 'out'
$cache = Join-Path $out 'qt-archives'
$sdkRoot = Join-Path $out 'qt-sdk'
$build = Join-Path $out 'motion-lab'
$cmake = 'D:/VS/Common7/IDE/CommonExtensions/Microsoft/CMake/CMake/bin/cmake.exe'
$ctest = Join-Path (Split-Path $cmake) 'ctest.exe'

if (!(Test-Path -LiteralPath $cmake)) {
    throw "CMake not found at $cmake"
}

$repository = 'https://download.qt.io/online/qtsdkrepository/windows_x86/desktop/qt6_6121/qt6_6121_msvc2022_64'
$modules = 'qtbase', 'qtdeclarative', 'qtsvg', 'qtshadertools'
$null = New-Item -ItemType Directory -Force -Path $cache, $sdkRoot

foreach ($module in $modules) {
    $component = 'qt.qt6.6121.win64_msvc2022_64'
    if ($module -eq 'qtshadertools') {
        $component = 'qt.qt6.6121.addons.qtshadertools.win64_msvc2022_64'
    }

    $archive = "6.12.1-0-202611180427${module}-Windows-Windows_11_24H2-MSVC2022-Windows-Windows_11_24H2-X86_64.7z"
    $url = "$repository/$component/$archive"
    $file = Join-Path $cache $archive

    Write-Host "Qt 6.12.1: $module"
    $hash = & curl.exe --fail --silent --show-error --location --connect-timeout 15 --retry 2 "$url.sha1"
    if ($LASTEXITCODE -ne 0 -or "$hash" -notmatch '^[a-fA-F0-9]{40}$') {
        throw "Cannot fetch the Qt checksum for $module"
    }

    if (!(Test-Path -LiteralPath $file) -or (Get-FileHash -LiteralPath $file -Algorithm SHA1).Hash -ne $hash) {
        & curl.exe --fail --location --connect-timeout 15 --retry 2 --output "$file.part" $url
        if ($LASTEXITCODE -ne 0) { throw "Download failed for $module" }
        if ((Get-FileHash -LiteralPath "$file.part" -Algorithm SHA1).Hash -ne $hash) {
            throw "Checksum mismatch for $module"
        }
        Move-Item -LiteralPath "$file.part" -Destination $file -Force
    }

    & tar.exe -xf $file -C $sdkRoot
    if ($LASTEXITCODE -ne 0) { throw "Extraction failed for $module" }
}

$config = Get-ChildItem -LiteralPath $sdkRoot -Recurse -Filter Qt6Config.cmake -File | Select-Object -First 1
if (!$config) { throw "Qt6Config.cmake not found in $sdkRoot" }
$prefix = $config.Directory.Parent.Parent.Parent.FullName
$qtBin = Join-Path $prefix 'bin'
$qtConf = Join-Path $qtBin 'qt.conf'
if (!(Test-Path -LiteralPath $qtConf)) {
    Set-Content -LiteralPath $qtConf -Encoding Ascii -Value '[Paths]', 'Prefix=..'
}
$env:PATH = "$qtBin;$env:PATH"

& $cmake -S $PSScriptRoot -B $build -G 'Visual Studio 18 2026' -A x64 '-DCMAKE_GENERATOR_INSTANCE=D:/VS,version=18.11.0.0' "-DCMAKE_PREFIX_PATH=$prefix"
if ($LASTEXITCODE -ne 0) { throw 'Motion Lab configuration failed' }

& $cmake --build $build --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw 'Motion Lab build failed' }

$exe = Join-Path $build 'Release/mtgram_motion_lab.exe'
$env:QT_ASSUME_STDERR_HAS_CONSOLE = '1'
& $ctest --test-dir $build -C Release --output-on-failure
if ($LASTEXITCODE -ne 0) { throw 'Motion Lab tests failed' }

$portable = Join-Path $out 'motion-lab-portable'
$null = New-Item -ItemType Directory -Force -Path $portable
$portableExe = Join-Path $portable 'mtgram_motion_lab.exe'
Copy-Item -LiteralPath $exe -Destination $portableExe -Force
& (Join-Path $qtBin 'windeployqt.exe') --release --no-translations --qmldir (Join-Path $PSScriptRoot 'motionlab') $portableExe
if ($LASTEXITCODE -ne 0) { throw 'Motion Lab deployment failed' }

Write-Host "Motion Lab EXE: $portableExe"
Start-Process -FilePath $portableExe -WindowStyle Normal
