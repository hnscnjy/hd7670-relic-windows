
---

## HD7670 AI Bundle (2026-12-03)

A **self-extracting one-click installer** is available in [Releases](https://github.com/hnscnjy/hd7670-relic-windows/releases):
`HD7670_AI_Bundle_Installer.exe` (380 MB).

It bundles Catalyst 15.7.1 (exposes `Turks` OpenCL), a D3D11-enabled llama.cpp that
works on pre-GCN HD 7670, optimized launch scripts, LibreHardwareMonitor, and an
auto-elevating `install.bat` that fixes the OpenCL registry and blackout settings.
See [bundle/BUNDLE.md](bundle/BUNDLE.md).

**Verified speeds on this hardware (HD 7670 / 2 GB VRAM):**

| Model / backend | Speed |
|---|---|
| SmolLM2-135M, D3D11 GPU | 189 tok/s |
| OurNet-300M, D3D11 GPU | 109 tok/s |
| Nemotron-30B, D3D11 `-ngl 8 -t 2` | 7.81 tok/s |
| relic + Turks OpenCL | 7.55 tok/s (Llama path CPU-only) |
| llama.cpp CPU baseline (135M) | 64.7 tok/s |

**Blackout fix:** board sensor hit 80 deg C with fan at 60%. Enter BIOS and set CPU Fan
to Full Speed 鈥?the ITE IT8655E chip rejects software fan control.