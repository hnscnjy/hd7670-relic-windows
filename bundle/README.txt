HD7670 AI Bundle - Catalyst 15.7.1 + D3D11 llama.cpp
=====================================================

Contents:
  driver\   Catalyst 15.7.1 installer (complete) + C0187327.inf + B187333 + CAT
  llama\    llama.cpp with D3D11 backend (HD7670/Turks works, 189 tok/s on 135M)
  tools\    LibreHardwareMonitor (temperature)
  config\   ModelManager.cmd + auto_mount scripts (Nemotron -ngl 8 -t 2, OurNet D3D11)
  install.bat  One-click installer (auto-elevates)

Install:
  Run install.bat as administrator. It installs driver + tools, fixes registry.
  REBOOT after install.

Verify after reboot:
  E:\AppDataMoved\llamacpp-d3d11\test-backend-ops.exe
  Should show: AMD Radeon HD 7670M, D3D11, operations OK.

Launch models:
  Desktop shortcut "Unified Model Launcher" -> ModelManager.cmd
  Option 2 = Nemotron-30B (D3D11 GPU assist, ~7.8 tok/s)
  Option 5 = OurNet-300M (D3D11, ~109 tok/s)

Models are NOT included (18GB+). Keep them in E:\AppDataMoved\models\.

IMPORTANT - blackout fix:
  Enter BIOS (Del) -> Advanced Mode (F7) -> Monitor -> Fan Configuration
  Set CPU Fan to FULL SPEED. The board sensor hit 80C with fan at 60%.
