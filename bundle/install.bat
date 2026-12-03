@echo off
setlocal EnableExtensions
title HD7670 AI Bundle - One-Click Installer

net session >nul 2>&1
if errorlevel 1 (
  echo Requesting administrator privileges...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

echo ============================================================
echo   HD7670 AI Bundle - Installer
echo   Catalyst 15.7.1 + D3D11 llama.cpp + Tools
echo ============================================================
echo.
echo This will:
echo   1. Install Catalyst 15.7.1 OpenCL driver (C0187327)
echo   2. Install D3D11 llama.cpp to E:\AppDataMoved\llamacpp-d3d11
echo   3. Install launch scripts + temperature tool
echo   4. Fix OpenCL registry + disable virtual display + prevent blackout
echo.
echo Press Ctrl+C now to abort, or any key to continue...
pause >nul

set "SRC=%~dp0"
set "DEST=E:\AppDataMoved\llamacpp-d3d11"
set "LLDIR=E:\AppDataMoved\llamacpp"

echo.
echo [1/5] Installing Catalyst 15.7.1 display driver...
echo       (this may take a few minutes, screen may flicker)
pnputil /add-driver "%SRC%driver\C0187327.inf" /install
pnputil /scan-devices
echo       Driver install requested. A REBOOT is required.

echo.
echo [2/5] Installing D3D11 llama.cpp to %DEST% ...
if not exist "%DEST%" mkdir "%DEST%" >nul 2>&1
xcopy /E /I /Y /Q "%SRC%llama\*" "%DEST%\" >nul 2>&1
echo       Done.

echo.
echo [3/5] Installing launch scripts to %LLDIR% ...
xcopy /Y /Q "%SRC%config\*" "%LLDIR%\" >nul 2>&1
echo       Done.

echo.
echo [4/5] Installing temperature tool...
xcopy /E /I /Y /Q "%SRC%tools\*" "E:\AppDataMoved\Temp\opencode\lhm\" >nul 2>&1
echo       Done.

echo.
echo [5/5] Fixing OpenCL registry / virtual display / power settings...
reg delete "HKLM\SOFTWARE\Khronos\OpenCL\Vendors" /v "E:\OpenCL_1800\amdocl64.dll" /f >nul 2>&1
reg add "HKLM\SOFTWARE\Khronos\OpenCL\Vendors" /v amdocl64.dll /t REG_DWORD /d 0 /f >nul 2>&1
powershell -NoProfile -Command "Get-PnpDevice -Class Display | Where-Object { $_.InstanceId -match 'MEDIALAB_VIRTUAL_DISPLAY' } | ForEach-Object { $p='HKLM:\SYSTEM\CurrentControlSet\Enum\'+$_.InstanceId+'\Control'; if(-not(Test-Path $p)){New-Item -Path $p -Force|Out-Null}; Set-ItemProperty -Path $p -Name ConfigFlags -Value 1 -Type DWord -ErrorAction SilentlyContinue }" >nul 2>&1
powercfg /change monitor-timeout-ac 0 >nul 2>&1
powercfg /change monitor-timeout-dc 0 >nul 2>&1
powercfg /change standby-timeout-ac 0 >nul 2>&1
powercfg /change standby-timeout-dc 0 >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v TdrLevel /t REG_DWORD /d 0 /f >nul 2>&1
reg add "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v TdrDelay /t REG_DWORD /d 60 /f >nul 2>&1
echo       Done.

echo.
echo ============================================================
echo   INSTALL COMPLETE
echo ============================================================
echo.
echo   NEXT STEPS:
echo   1. REBOOT now (required for driver).
echo   2. After reboot: check Turks OpenCL with:
echo      E:\AppDataMoved\llamacpp-d3d11\test-backend-ops.exe
echo   3. Launch models: desktop "Unified Model Launcher" shortcut.
echo      Option 2 = Nemotron-30B (D3D11, -ngl 8 -t 2, ~7.8 tok/s)
echo      Option 5 = OurNet-300M (D3D11, ~109 tok/s)
echo.
echo   IMPORTANT: enter BIOS and set CPU Fan to FULL SPEED.
echo   (Temperature #1 was 80C, fan was only 60%% -> blackouts)
echo.
pause
exit /b 0
