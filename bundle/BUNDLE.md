# HD7670 AI Bundle 鈥?one-click installer

A self-extracting installer that restores the full working setup on this machine:

- **Catalyst 15.7.1** driver (C0187327.inf + B187333) 鈥?exposes `Turks` OpenCL GPU compute
- **llama.cpp with D3D11 backend** 鈥?works on pre-GCN HD 7670 (Turks)
- **Optimized launch scripts** 鈥?Nemotron-30B `-ngl 8 -t 2` (~7.8 tok/s), OurNet-300M D3D11 (~109 tok/s)
- **LibreHardwareMonitor** 鈥?temperature
- **install.bat** 鈥?auto-elevating installer (driver + tools + registry fixes)

## Download
Release asset: `HD7670_AI_Bundle_Installer.exe` (380 MB). Models are NOT included (18 GB+, keep in `E:\AppDataMoved\models\`).

## Install
1. Double-click the exe 鈫?confirm UAC.
2. install.bat installs driver, tools, fixes registry + virtual display + power timeouts.
3. **Reboot**.
4. Verify: `E:\AppDataMoved\llamacpp-d3d11\test-backend-ops.exe` 鈫?`AMD Radeon HD 7670M, D3D11, OK`.
5. Launch models: desktop "Unified Model Launcher" shortcut (option 2 / 5).

## IMPORTANT 鈥?blackout fix
The board sensor hit **80掳C** with the fan at only **60%**. Enter BIOS (Del) 鈫?Advanced Mode (F7) 鈫?Monitor 鈫?Fan Configuration 鈫?set CPU Fan to **FULL SPEED**. Software fan control was rejected by the ITE IT8655E chip.

## Results (verified)
| Setup | Speed |
|---|---|
| SmolLM2-135M, D3D11 GPU | 189 tok/s |
| OurNet-300M, D3D11 GPU | 109 tok/s |
| Nemotron-30B, `-ngl 8 -t 2` D3D11 | 7.81 tok/s |
| relic + Turks OpenCL | 7.55 tok/s (Llama path is CPU-only) |
| llama.cpp CPU baseline | 64.7 tok/s (135M) |

## OpenCL compatibility chain
1. `CL_PLATFORM_NOT_FOUND_KHR(-1001)` = dangling ICD in `HKLM\SOFTWARE\Khronos\OpenCL\Vendors` 鈫?removed 鈫?`np=1` stable.
2. Crimson 16.2.1/16.301 `amdocl64.dll` 1912.5 does NOT expose GPU compute for pre-GCN.
3. Catalyst 15.7.1 `amdocl64.dll` 1800.8 + C0187327.inf 鈫?`CL_DEVICE_TYPE_GPU=0x4 Turks` exposed.
4. D3D11 backend works on pre-GCN where OpenCL LLM backends don't.