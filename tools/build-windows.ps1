<#
.SYNOPSIS
Reproducible Windows build of relic (OpenCL 1.2 GGUF runtime) for an AMD
TeraScale 2 GPU such as the Radeon HD 7670 / Turks.

.PREREQUISITES
  - Git, CMake, tar (Windows built-in)
  - Internet access (downloads winlibs MinGW-w64 once)
  - A checkout of https://github.com/chronokairo/relic

.EXAMPLE
  .\tools\build-windows.ps1 -RelicDir C:\src\relic
#>
param(
    [Parameter(Mandatory=$true)][string]$RelicDir,
    [string]$WorkDir = (Join-Path $PSScriptRoot '..\_build'),
    [string]$MinGwUrl = 'https://github.com/brechtsanders/winlibs_mingw/releases/download/16.2.0posix-23.1.3-14.0.0-ucrt-r3/winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip'
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
New-Item -ItemType Directory -Force $WorkDir | Out-Null
$WorkDir = (Resolve-Path $WorkDir).Path
$bin = Join-Path $WorkDir 'mingw\mingw64\bin'

# 1. Apply the local Windows patches (idempotent).
$cm = Join-Path $RelicDir 'CMakeLists.txt'
if (-not (Select-String -Path $cm -Pattern 'server_stub.cpp' -Quiet)) {
    git -C $RelicDir apply (Join-Path $root 'patches\CMakeLists.patch')
    Copy-Item (Join-Path $root 'patches\server_stub.cpp') (Join-Path $RelicDir 'src\server_stub.cpp') -Force
    Write-Host 'Applied Windows patches.'
}

# 2. Portable MinGW-w64 if needed.
if (-not (Test-Path (Join-Path $bin 'g++.exe'))) {
    $zip = Join-Path $WorkDir 'mingw.zip'
    if (-not (Test-Path $zip)) {
        Write-Host 'Downloading MinGW-w64 (~264 MB)...'
        curl.exe -sL -m 1800 -o $zip $MinGwUrl
    }
    if (-not (Test-Path (Join-Path $WorkDir 'mingw'))) {
        New-Item -ItemType Directory -Force (Join-Path $WorkDir 'mingw') | Out-Null
        tar.exe -xf $zip -C (Join-Path $WorkDir 'mingw')
    }
}

# 3. Generate an import library from the system OpenCL.dll (no SDK needed).
$ocl = Join-Path $WorkDir 'opencl'
New-Item -ItemType Directory -Force $ocl | Out-Null
Copy-Item 'C:\Windows\System32\OpenCL.dll' (Join-Path $ocl 'OpenCL.dll') -Force
Push-Location $ocl
& (Join-Path $bin 'gendef.exe') OpenCL.dll | Out-Null
& (Join-Path $bin 'dlltool.exe') --dllname OpenCL.dll --def OpenCL.def --output-lib OpenCL.lib
Pop-Location

# 4. Configure + build.
$bld = Join-Path $WorkDir 'relic-build'
$headers = Join-Path $RelicDir 'caicos_inference\llama.cpp\opencl-headers'
& cmake -S $RelicDir -B $bld -G 'MinGW Makefiles' `
    -DCMAKE_MAKE_PROGRAM=(Join-Path $bin 'mingw32-make.exe') `
    -DCMAKE_BUILD_TYPE=Release `
    -DCMAKE_CXX_COMPILER=(Join-Path $bin 'g++.exe') `
    -DOpenCL_INCLUDE_DIR=$headers `
    -DOpenCL_LIBRARY=(Join-Path $ocl 'OpenCL.lib')
& cmake --build $bld --target relic_test -- -j 8
& cmake --build $bld --target relic -- -j 8

Write-Host "`nBuild complete in $bld"
Write-Host 'Run first (safe, needs no model):'
Write-Host "  cd '$bld'; .\relic_test.exe --platform 0 --device 0"
