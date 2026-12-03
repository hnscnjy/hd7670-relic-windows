# HD 7670 (Turks) — OpenCL Compatibility Breakthrough + LLM Acceleration (2026-12-03)

**TL;DR (updated 2026-12-03):** We achieved **OpenCL compatibility on HD 7670/Turks** by
switching from Crimson 16.2.1 to **Catalyst 15.7.1** display driver. The 15.7.1
`amdocl64.dll` (10.0.1800.8) exposes `CL_DEVICE_TYPE_GPU = Turks` (0x4, 6 CU, 2 GB),
while Crimson 16.2.1/16.301's `amdocl64.dll` (10.0.1912.5) does **not** expose GPU
compute for pre-GCN. **But LLM acceleration is still not achieved**: relic's Llama
path is pure CPU (zero `cl*` calls), and relic+Turks ~7.5 tok/s is far below
llama.cpp CPU 64.7 tok/s. **Use llama.cpp + CPU `-ngl 0` for local LLMs.**

---

## OpenCL Compatibility Breakthrough (2026-12-03)

### The Problem
- Crimson 16.2.1 / 16.301 `amdocl64.dll` (10.0.1912.5): `CL_DEVICE_TYPE_GPU err=-1 n=0`
  (CPU only, no Turks GPU compute for pre-GCN)
- `CL_PLATFORM_NOT_FOUND_KHR(-1001)` non-deterministic: dangling ICD in
  `HKLM\SOFTWARE\Khronos\OpenCL\Vendors` (enabled but pointing to nonexistent DLL)

### The Fix
1. Delete dangling ICD → only `amdocl64.dll=0x0` remains → `clGetPlatformIDs err=0 np=1` stable
2. Install **Catalyst 15.7.1** display driver (`C0187327.inf` 15.200.1062.1002 + `B187333`)
3. Result: `CL_DEVICE_TYPE_GPU err=0 n=2`, `Turks` device exposed, `OpenCL initialized: Turks`

### Verification
```
amdocl64.dll: 47,785,472  10.0.1800.8  OpenCL 2.0 AMD-APP (1800.8)
clGetPlatformIDs err=0 np=1
clGetDeviceIDs GPU err=0 n=2 → Turks 0x4 CU=6 2048MB
relic --list-devices: Turks [GPU] (2048.0 MB)
```

### LLM Acceleration (still not achieved)
- relic Llama path: pure CPU (zero `cl*` calls in `LlamaDecoderAdapter::forward()`)
- relic+Turks: ~7.5 tok/s vs llama.cpp CPU: 64.7 tok/s
- Turks hardware: pre-GCN/TeraScale2, 6 CU, no FP16/int8 dot, 2 GB, OpenCL 2.0 max
- **Use llama.cpp + CPU `-ngl 0`**

### 3D CAD Compatibility
- 15.7.1 OpenGL driver (`atiumd64.dll` 9.14.10.01128) supports OpenGL 4.5 on HD 7670
- UG NX 2605 (requires OpenGL 2.0+) and 中望 2007 (OpenGL 1.5+) both work
- UG NX process confirmed running (`ugraf.exe` Responding=True)

---

## Original Findings (2026-12-02)

An AMD Radeon HD 7670 (Turks, TeraScale 2 / VLIW5, 2 GB) cannot accelerate
llama.cpp — its OpenCL backend hard-requires OpenCL C 2.0 + FP16 and the real model
loads crashed the card three times. But the third-party runtime
[`chronokairo/relic`](https://github.com/chronokairo/relic) is written for exactly this
class of legacy hardware: pure f32 OpenCL 1.2 kernels, no FP16, no subgroups, and a
512 MB per-allocation ceiling. We built it on Windows with portable MinGW and ran a
real 135M-parameter GGUF **fully on the GPU (30/30 layers), no TDR/BSOD**. It works —
but it is **not faster than the same engine on CPU** (6.71–6.89 tok/s vs 6.53 tok/s).

This repo contains the findings, the reproducible Windows build recipe, our small
patches, our synthetic GEMV benchmark, and the raw evidence logs. It does **not**
repackage relic's source (MIT) or any model file.

## Hardware / environment

| Item | Value |
| --- | --- |
| GPU | AMD Radeon HD 7670, `PCI\VEN_1002&DEV_675B&SUBSYS_7670174B`, Sapphire |
| Architecture | Turks / TeraScale 2, VLIW5, 6 CU, 650 MHz |
| OpenCL | `AMD Accelerated Parallel Processing`, **OpenCL C 1.2**, no `cl_khr_fp16`, no SVM |
| Memory | 2048 MB global, **512 MB max single allocation** |
| Driver | AMD Crimson 16.301.1901.0 (stock, unmodified) |
| Host | Ryzen 7 3700X, 31.9 GB RAM, Windows |
| Toolchain | Portable MinGW-w64 16.2.0 (no MSVC installed) |

No kernel driver was installed, no driver was replaced, no INF was bound. All tests
ran against the stock AMD WDDM driver.

## Evidence

### 1. `relic_test.exe` — mock-model self test (safe: no GGUF)

All 10 f32 kernels (`rms_norm_f32`, `matmul_f32`, `matmul_f32_nt`, `rope_f32`,
`softmax_f32`, `silu_f32`, `add_f32`, `mul_f32`, `copy_f32`, `fill_f32`) compile and
execute on Turks, and every numerical / planner / pinned-memory test passes.

See [`evidence/relic_test_out.txt`](evidence/relic_test_out.txt).

### 2. Synthetic GEMV — `tools/bench_gemv.c` (N=4096, K=4096)

| Path | ms/iter | Effective bandwidth |
| --- | ---: | ---: |
| GPU `gemv_f32_nt` | 10.43 | 6.44 GB/s |
| GPU `gemv_q8_0` | 4.18 | 4.27 GB/s |
| GPU `gemv_q4_0` | 4.80 | 1.97 GB/s |
| CPU f32, single thread | 12.66 | 5.30 GB/s |

See [`evidence/bench_gemv_out2.txt`](evidence/bench_gemv_out2.txt).

### 3. Real GGUF — SmolLM2-135M-Instruct, 30/30 layers on GPU

| Config | Prompt | Generation | Sample output |
| --- | ---: | ---: | --- |
| Q4_0, GPU | 8.46 tok/s | **6.71 tok/s** | `Emily Wilson. I'm a 100000000` |
| Q8_0, GPU | 8.57 tok/s | **6.89 tok/s** | `Emily, and I'm thrilled to be here today...` |
| Q4_0, `--cpu` (same engine) | 8.41 tok/s | **6.53 tok/s** | identical to GPU |

See [`evidence/relic_gpu_out.txt`](evidence/relic_gpu_out.txt),
[`evidence/relic_gpu_q8_out.txt`](evidence/relic_gpu_q8_out.txt),
[`evidence/relic_cpu_out.txt`](evidence/relic_cpu_out.txt).

## What we learned

1. **The "impossible" part is possible.** Turks can run a real GGUF on the GPU with a
   pure OpenCL 1.2 runtime. The earlier crashes were caused by llama.cpp's OpenCL
   backend requiring OpenCL C 2.0 + FP16 — not by an absolute hardware inability.
2. **It is not an acceleration.** GPU 6.7–6.9 tok/s vs 6.53 tok/s on the same engine.
   Q8 kernels have 2.2× the synthetic GEMV throughput of Q4, yet only +2.7% end to end.
   The bottleneck is per-token kernel-submission overhead (~30 layers × many small
   kernels), not memory bandwidth. Beating the CPU needs kernel fusion, not a
   different quantization or a CMake flag.
3. **A 30B model is still impossible on this card.** 135M Q4_0 is 92 MB; 30B Q4 is
   ~18 GB. The 2 GB VRAM / 512 MB allocation ceiling is a hard wall.
4. **Do not compare relic's 6.53 tok/s CPU number with llama.cpp's ~9–10 tok/s on a
   30B model.** Relic's CPU path is not AVX2-optimized like llama.cpp.

Full search + experiment log (including other open-source projects examined):
[`FINDINGS.md`](FINDINGS.md).

## Repository layout

```
.
├── FINDINGS.md                  # full evidence report (sanitized local paths)
├── patches/
│   ├── CMakeLists.patch         # swap POSIX server.cpp for a Windows stub
│   └── server_stub.cpp          # no-op server/interactive stubs
├── tools/
│   ├── bench_gemv.c             # synthetic OpenCL GEMV benchmark (our code)
│   └── build-windows.ps1        # reproducible build recipe
└── evidence/                    # raw stdout logs from every experiment
```

## Reproduce

See [`tools/build-windows.ps1`](tools/build-windows.ps1). Short version:

1. Get `chronokairo/relic`, apply `patches/CMakeLists.patch`, copy
   `patches/server_stub.cpp` into `src/`.
2. Get portable MinGW-w64 (we used winlibs GCC 16.2.0, POSIX/UCRT).
3. From `C:\Windows\System32\OpenCL.dll`, generate `OpenCL.def` with `gendef` and
   `OpenCL.lib` with `dlltool`. Khronos headers are bundled inside relic under
   `caicos_inference/llama.cpp/opencl-headers`.
4. Configure with CMake (`-G "MinGW Makefiles"`, point `OpenCL_INCLUDE_DIR` and
   `OpenCL_LIBRARY` at the above), then build `relic_test` and `relic`.
5. Run `relic_test.exe --platform 0 --device 0` first — it needs no model and is safe.

You need a GGUF that relic supports (FP16/Q8_0/Q4_0; we used SmolLM2-135M-Instruct)
to reproduce the real-model numbers. Model files are not included.

## Credits / licence

- [`chronokairo/relic`](https://github.com/chronokairo/relic) — MIT. We only add local
  build patches and benchmarks; we do not redistribute its source here.
- [`Triang3l/Catanalyst`](https://github.com/Triang3l/Catanalyst) — explained the
  D3DKMT-based Windows submission path used by terakan's Windows demo.
- MinGW-w64 / winlibs, Khronos OpenCL headers.
- Files authored here (`tools/`, `patches/`, evidence logs, notes) are released under
  MIT; see `LICENSE`.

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