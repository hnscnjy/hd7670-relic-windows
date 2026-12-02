# HD 7670 (Turks) LLM on Windows — OpenCL 1.2 prove-out

**TL;DR:** An AMD Radeon HD 7670 (Turks, TeraScale 2 / VLIW5, 2 GB) cannot accelerate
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
