
---

## HD7670 AI Bundle (2026-12-03)

A **self-extracting one-click installer** is in [Releases](https://github.com/hnscnjy/hd7670-relic-windows/releases):
`HD7670_AI_Bundle_Installer.exe` (380 MB).

Bundles Catalyst 15.7.1 (exposes `Turks` OpenCL), D3D11-enabled llama.cpp (works on
pre-GCN HD 7670), optimized launch scripts, LibreHardwareMonitor, and an auto-elevating
`install.bat` that fixes OpenCL registry + blackout settings. See [bundle/BUNDLE.md](bundle/BUNDLE.md).

| Model / backend | Speed |
|---|---|
| SmolLM2-135M, D3D11 GPU | 189 tok/s |
| OurNet-300M, D3D11 GPU | 109 tok/s |
| Nemotron-30B, D3D11 `-ngl 8 -t 2` | 7.81 tok/s |
| llama.cpp CPU baseline (135M) | 64.7 tok/s |

**Blackout fix:** board sensor hit 80C with fan at 60%. Set CPU Fan to Full Speed in BIOS.