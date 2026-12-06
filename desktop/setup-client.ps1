param(
    [switch]$ToolchainOnly,
    [switch]$FetchOnly,
    [switch]$BuildTdLib,
    [switch]$TdLibOnly
)
$ErrorActionPreference = 'Stop'
$out = Join-Path $PSScriptRoot 'out'
$null = New-Item -ItemType Directory -Force -Path $out
$env:CARGO_HOME = Join-Path $out 'cargo'
$env:RUSTUP_HOME = Join-Path $out 'rustup'
$env:RUSTUP_TOOLCHAIN = '1.100.1-x86_64-pc-windows-msvc'
$rustBin = Join-Path $env:CARGO_HOME 'bin'
$env:PATH = "$rustBin;$env:PATH"

if (!(Test-Path -LiteralPath (Join-Path $rustBin 'cargo.exe'))) {
    $installer = Join-Path $out 'rustup-init.exe'
    & curl.exe --fail --location --connect-timeout 20 --output $installer 'https://win.rustup.rs/x86_64'
    if ($LASTEXITCODE -ne 0) { throw 'Rustup download failed' }
    & $installer -y --no-modify-path --default-host x86_64-pc-windows-msvc --default-toolchain 1.100.1 --profile minimal
    if ($LASTEXITCODE -ne 0) { throw 'Rust installation failed' }
}

& (Join-Path $rustBin 'rustc.exe') --version
if ($LASTEXITCODE -ne 0) { throw 'Rust toolchain unavailable' }
if ($ToolchainOnly) { return }

$cxxQtSource = Join-Path $out 'cxx-qt-cmake-0.10.0'
$corrosionSource = Join-Path $out 'corrosion-0.5.2'
if ($FetchOnly) {
    & (Join-Path $rustBin 'cargo.exe') fetch --manifest-path (Join-Path $PSScriptRoot 'client/Cargo.toml')
    if ($LASTEXITCODE -ne 0) { throw 'Cargo dependencies could not be downloaded' }
    if (!(Test-Path -LiteralPath (Join-Path $cxxQtSource 'CMakeLists.txt'))) {
        & git clone --depth 1 --branch 0.10.0 https://github.com/kdab/cxx-qt-cmake.git $cxxQtSource
        if ($LASTEXITCODE -ne 0) { throw 'CXX-Qt CMake integration could not be downloaded' }
    }
    if (!(Test-Path -LiteralPath (Join-Path $corrosionSource 'CMakeLists.txt'))) {
        & git clone --depth 1 --branch v0.5.2 https://github.com/corrosion-rs/corrosion.git $corrosionSource
        if ($LASTEXITCODE -ne 0) { throw 'Corrosion could not be downloaded' }
    }
    return
}

$cmake = 'D:/VS/Common7/IDE/CommonExtensions/Microsoft/CMake/CMake/bin/cmake.exe'
$qt = Join-Path $out 'qt-sdk'
$build = Join-Path $out 'telegram-client'
$portable = Join-Path $out 'telegram-client-portable'
$qtBin = Join-Path $qt 'bin'
$env:PATH = "$qtBin;$env:PATH"
$generator = @('-G', 'Visual Studio 18 2026', '-A', 'x64', '-DCMAKE_GENERATOR_INSTANCE=D:/VS,version=18.11.0.0')
if (!(Test-Path -LiteralPath (Join-Path $qtBin 'qmake.exe'))) {
    throw 'Qt SDK not found. Run desktop/setup-motion-lab.ps1 first.'
}

if ($BuildTdLib -or $TdLibOnly) {
    $tdPin = 'd18edaa2992e9caf2968d44b5fb8bec52ebd1e66'
    $tdSource = Join-Path $out "tdlib-$tdPin"
    $tdBuild = Join-Path $out 'tdlib-build'
    $dependencies = Join-Path $tdBuild 'vcpkg'
    $vcpkg = 'D:/VS/VC/vcpkg'
    $env:VCPKG_DEFAULT_BINARY_CACHE = Join-Path $out 'vcpkg-binary-cache'
    $env:VCPKG_DOWNLOADS = Join-Path $out 'vcpkg-downloads'
    $null = New-Item -ItemType Directory -Force -Path $env:VCPKG_DEFAULT_BINARY_CACHE, $env:VCPKG_DOWNLOADS

    if (!(Test-Path -LiteralPath (Join-Path $tdSource '.git'))) {
        & git init $tdSource
        if ($LASTEXITCODE -ne 0) { throw 'TDLib repository setup failed' }
    }
    & git -C $tdSource cat-file -e $tdPin
    if ($LASTEXITCODE -ne 0) {
        & git -C $tdSource fetch --depth 1 https://github.com/tdlib/td.git $tdPin
        if ($LASTEXITCODE -ne 0) { throw 'TDLib source download failed' }
    }
    & git -C $tdSource checkout --detach $tdPin
    if ($LASTEXITCODE -ne 0) { throw 'TDLib checkout failed' }

    & "$vcpkg/vcpkg.exe" install "--x-manifest-root=$PSScriptRoot/client" "--x-install-root=$dependencies" --triplet x64-windows --host-triplet x64-windows
    if ($LASTEXITCODE -ne 0) { throw 'TDLib dependencies failed to install' }

    $gperf = Get-ChildItem -LiteralPath (Join-Path $dependencies 'x64-windows/tools') -Recurse -Filter gperf.exe -File |
        Select-Object -First 1
    if (!$gperf) { throw 'gperf.exe not found' }
    & $cmake -S $tdSource -B $tdBuild @generator "-DCMAKE_TOOLCHAIN_FILE=$vcpkg/scripts/buildsystems/vcpkg.cmake" "-DVCPKG_INSTALLED_DIR=$dependencies" "-DGPERF_EXECUTABLE=$($gperf.FullName)"
    if ($LASTEXITCODE -ne 0) { throw 'TDLib configuration failed' }
    & $cmake --build $tdBuild --config Release --target tdjson --parallel 2
    if ($LASTEXITCODE -ne 0) { throw 'TDLib build failed' }

    $dll = Get-ChildItem -LiteralPath $tdBuild -Recurse -Filter tdjson.dll -File | Select-Object -First 1
    if (!$dll) { throw 'tdjson.dll not found after build' }
    $null = New-Item -ItemType Directory -Force -Path $portable
    Copy-Item -LiteralPath $dll.FullName -Destination $portable -Force
    Get-ChildItem -LiteralPath (Join-Path $dependencies 'x64-windows/bin') -Filter '*.dll' -File |
        Copy-Item -Destination $portable -Force
    Write-Host "TDLib: $portable\tdjson.dll"
    if ($TdLibOnly) { return }
}

$localDeps = @()
if ((Test-Path -LiteralPath (Join-Path $cxxQtSource 'CMakeLists.txt')) -and
    (Test-Path -LiteralPath (Join-Path $corrosionSource 'CMakeLists.txt'))) {
    $localDeps += "-DFETCHCONTENT_SOURCE_DIR_CXXQT=$cxxQtSource"
    $localDeps += "-DFETCHCONTENT_SOURCE_DIR_CORROSION=$corrosionSource"
    $env:CARGO_NET_OFFLINE = 'true'
}
& $cmake -S $PSScriptRoot -B $build @generator @localDeps "-DCMAKE_PREFIX_PATH=$qt" -DMTGRAM_BUILD_CLIENT=ON -DMTGRAM_BUILD_MOTION_LAB=OFF
if ($LASTEXITCODE -ne 0) { throw 'MtGram configuration failed' }
& $cmake --build $build --config Release --parallel
if ($LASTEXITCODE -ne 0) { throw 'MtGram build failed' }

$ctest = Join-Path (Split-Path $cmake) 'ctest.exe'
& $ctest --test-dir $build -C Release --output-on-failure
if ($LASTEXITCODE -ne 0) { throw 'MtGram tests failed' }

$null = New-Item -ItemType Directory -Force -Path $portable
$exe = Join-Path $portable 'mtgram.exe'
Copy-Item -LiteralPath (Join-Path $build 'Release/mtgram.exe') -Destination $exe -Force
& (Join-Path $qtBin 'windeployqt.exe') --release --no-translations --qmldir (Join-Path $PSScriptRoot 'client') $exe
if ($LASTEXITCODE -ne 0) { throw 'MtGram deployment failed' }
Write-Host "MtGram EXE: $exe"
