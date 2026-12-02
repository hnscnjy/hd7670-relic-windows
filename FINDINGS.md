# AMD 逆向/破解开源项目全网查找报告（HD7670 / Turks 0x675B）

日期：2026-12-02
背景：此前判断"没有 Windows Vulkan ICD、Linux 驱动无法改造为 Windows 用、没有开源破解项目"。
本次改用**单词关键词 + GitHub API 直连**（此前长查询全返回 0 是查询方式问题，不是限流），找到多个真实项目。**本报告的结论修正了"开源界无人做"那一句，但核心加速结论不变。**

---

## 一、搜索方法

| 通道 | 结果 |
|---|---|
| `r.jina.ai` 代理 / Bing / Google / DuckDuckGo / Baidu | 全部 Transport error 或被本地化污染，不可用 |
| GitHub API **长查询**（`amd driver crack reverse engineer`） | 全返回 0（查询方式问题） |
| GitHub API **单词查询**（`r600` / `amdgpu` / `terascale` / `terakan` / `vulkan+terascale`） | ✅ 有效，返回 49 / 972 / 29 / 8 / 2 个仓库 |
| 直连 Bing（webfetch） | 部分可用，但被本地化结果污染 |

---

## 二、找到的项目清单（按相关性）

### 1. `yuchenlin4827-hitch/radeon-windows` —— 最对口：开源 Windows TeraScale 驱动栈
- 描述：*Open-source Radeon (TeraScale) driver stack for Windows: WDDM 2.0 KMD + terakan Vulkan 1.0. HD 6490M/7470M first, full TeraScale family supported.*
- 2026-11-07 新建，MIT，0 stars，**但 commit 历史是真实开发**：M3.4a 将 CAICOS PFP(1120)/ME(1376) 微码嵌入，**提交明确写 "TURKS_me 实测 == CAICOS_me"**；ring/VRAM/GRBM 从 Linux `r600d.h`/`evergreend.h`/`r600_cs.c` 移植；测试签名链（自签 CodeSigning → `signtool` 签 sys → `inf2cat` 生成/签 cat）；CI 289 单测 + 175 e2e；一个 merge commit 有 GitHub 验证的 PGP 签名。
- **6 个真实 release**，最新 `v0.2.4-alpha`（402,036 B）。
- **决定性证据**：`rokmd.inf` 第 293 行 `%rokmd_TeraScale.DeviceDesc% = rokmd_Install, PCI\VEN_1002&DEV_675B` —— **我们的 HD7670 精确 DID 在支持表内**。
- **但 INSTALL.txt 第 149–151 行明确**：
  > 当前版本为 M3.4a：M2 全量 WDDM 2.0 DDI/escape/模拟设备 + CP 微码内嵌与 ring 初始化观测路径（默认关闭）；**尚不具备真实渲染能力**；**真实 ring 提交是 M3.4b，UMD（terakan Vulkan）接入是 M4 里程碑**。
  > 绑定后设备出现黄色感叹号/代码 43 属 alpha 阶段预期；双显卡/独显直连绑定后可能短暂黑屏或无输出，请准备安全模式回退。请勿在生产环境使用。

### 2. `shipa-2/mesa-terakan-ai-remake` —— AI 辅助重制 Mesa Terakan（Vulkan 1.1）
- 完整 Mesa 源码树（477 MB），默认分支 `Terakan_state_rework`，C，9 stars。
- README 实测状态：**CAICOS(Evergreen/R8xx) 上 Vulkan 1.1.318**，48 个 compute CTS safe cases 全过，DXVK D3D11 游戏（Katamari / Disco Elysium）渲染，vkQuake3 可跑；`dEQP-VK.api.copy_and_blit.core.resolve_image` 102/102。
- **TeraScale 1 (R600/R700)：渲染不工作**。提交默认关闭（`TERAKAN_DEBUG_TERASCALE_1_SUBMIT=1` 才允许），README 明确"在此路径提交真实工作会锁死适配器并需要重启"。
- 是 **Linux Mesa 驱动**，Windows UMD 尚未完成（对应上面项目的 M4）。

### 3. 其他相关（均非 Windows 可用路径）
- `andrewgigena/mesa-terakan`（448 MB，分支 `Terakan`）、`Oichkatzelesfrettschen/mesa-26-gororoba`（Mesa 26 + Terakan 工作区留存）
- `Jazzzny/TeraScaleFixup`：macOS Lilu 插件，让不受支持的 AMD TeraScale GPU 在 macOS 工作
- `kouta-kun/RadeonNI-OSX`：Radeon/TeraScale + Mesa 移植到 OS X PowerPC
- `decaf-emu/addrlib`：r600/r700 地址库；`databuser/doc-driver`：DirectFB R600 驱动文档
- `carlushuang/gcnasm`：GCN 汇编（我们是 VLIW5，不适用）
- `ROCm/amdgpu`、`GPUOpen-Drivers/AMDVLK`：均只支持 GCN/RDNA，Turks 不在列表

---

## 三、只读实测（`tools\gpu_probe.exe`，未安装、未碰内核）

```
description : AMD Radeon HD 7670
hardware id : PCI\VEN_1002&DEV_675B&SUBSYS_7670174B&REV_00
driver ver  : 16.301.1901.0  (AMD 官方)
[1.5] hypervisor present: "Microsoft Hv"  (WSL2/Hyper-V)
[2]   WDDM UMD: aticfx64.dll (DX9/10/11), amdxc64.dll (DX12), d3d10warp.dll
      ^^^ terakan/rokmd 集成后此处应出现对应 DLL  —— 目前没有
[2.5] Vulkan ICD manifests: HKLM/HKCU 均无
[3]   vkCreateInstance failed, VkResult=-9 (VK_ERROR_INCOMPATIBLE_DRIVER)
```

与既有结论一致：**系统确实没有 Vulkan ICD**；这个开源栈也**尚未提供 Terakan Windows UMD DLL**。

---

## 四、能否用来加速我们的 AI？—— 诚实结论

**不能，当前不可用。** 理由链条：

1. `radeon-windows` 的 KMD 只到 **M3.4a：无真实渲染能力**，Vulkan UMD 是 **M4（未完成）**；装上只会得到"驱动加载 + 只读寄存器快照"， DX12/DX11 仍走 AMD 官方 DLL。
2. Terakan（Linux Mesa）虽在 CAICOS 上跑通 Vulkan 1.1 + compute CTS，但**没有 Windows ICD DLL**；Turks 与 CAICOS 微码相同只说明"有可能移植"，不等于"已可用"。
3. 即使将来 Vulkan 通了，**VRAM 2 GB 可寻址 / 512 MB 每次分配**仍是硬墙；真实 ≥0.5B 模型在本机 3 次崩溃（花屏/蓝屏）与驱动无关，是容量/带宽问题。
4. 安装 KMD 的前提（**关闭 Secure Boot + 关闭 HVCI/内存完整性 + testsigning + 导入自签证书 + 设备管理器"从磁盘安装"强制绑定**）会带来真实黑屏/代码 43/蓝屏风险；本机还检测到 Hyper-V，进一步复杂化。

**本次修正了什么**：此前说"开源界没人做 AMD 老卡驱动"是错的 —— 有人在做，而且 Turks 精确 DID 已被覆盖微码兼容。
**什么没变**：这张卡仍不能加速本地大模型；最优方案仍是 CPU `llama-server` + `-lm none --cpu-moe -ctk q8_0 -ctv q8_0 -fa on -ngl 0`（约 9–10 tok/s）+ 保留 `h767-server` 做小型 D3D11/OpenCL 计算 + 完整回滚。

---

## 五、如果用户坚持要实验（严格边界）

- 只做**用户态只读**：`tools\gpu_probe.exe`（已实测，安全）。
- **不要**运行 `install.cmd` / 绑定 rokmd / 打开 `EnableRing` —— 除非在物理机、有系统还原点、能进安全模式，且接受代码 43/黑屏/需重装 AMD 驱动。
- 任何实验前确认 `<backup>` 与我们的 `HD7670_AI_Driver_Setup.exe` 内含回滚件可用。

## 六、产物位置
- 下载包：`<WORK>\amd_search\radeon-open-kmd-v0.2.4-alpha-x64.zip`
- 解包：`<download>\kmd024\`
- 探测输出：`<WORK>\amd_search\gpu_probe_out.txt`
- 报告：本文件

---

## 七、第二轮全网扫描（2026-12-02，"全部 git"）

### 7.1 覆盖范围与限制

| 平台 | 查询数 | 结果 | 备注 |
|---|---|---|---|
| GitHub Search API | 30 个单词/短词查询 | 有效 | `terascale` 29、`r600` 49、`vliw` 188、`terakan` 8、`caicos` 113、`hd5000` 3、`hd6000` 5、`wddm` 717、`opencl legacy` 35、`hd7670` **0**、`rv670` **0** |
| GitLab.com API | 7 | 有效，无相关新项目 | 仅 Mesa/AMD 官方镜像与无关同名项目 |
| Gitee API v5 | 8 | 全部返回 0 | 无 token 时搜索接口不返回数据，**不能据此断定 Gitee 无项目** |
| Codeberg API | 7 | 全部 HTTP 429 | 被限流，未取得结果（该站体量小，预期无 TeraScale 驱动项目） |

GitHub 查询中有 3 个（`rs880`、`radeon legacy`、`ati driver`）被 403 限流；其余均完成。原始结果保存在
`evidence/scan_all.jsonl` 与 `scan_other.jsonl`。

### 7.2 本轮新发现（按可用性排序）

| 项目 | 是什么 | 对本机可用性 | 结论 |
|---|---|---|---|
| `chronokairo/relic` | OpenCL 1.2/3.0 的 GGUF 推理运行时，明确以 "AMD Radeon / Caicos / Terascale、1–4 GB VRAM" 为目标；自带纯 f32、无 FP16、无 subgroup 的 `caicos` kernel 与 mock-model 自测 | **源码可读、Windows CMake 可尝试构建**；作者只在 GTX 1650 / Intel UHD 上验证过，**从未在真实 TeraScale 上跑通**；仓库内 `devices.json` 只有 PoCL CPU 设备 | 唯一"为这张卡写代码"的项目；但即便跑通，性能上限仍低于 CPU（见 7.3） |
| `nipegun/llama.cpp-opencl` | llama.cpp 分支，手写 OpenCL 1.1/1.2 kernel，兼容表**明确列出 HD 7670**（Linux Clover，OpenCL 1.1） | 构建说明只针对 Debian 13；Windows 需自行移植构建；未在 TeraScale 上验证 | 证明"HD7670 能跑 OpenCL 推理"在 Linux 侧成立，但不等于 Windows 可用，也不等于比 CPU 快 |
| `Triang3l/Catanalyst` | D3DKMT 调用拦截器（Detours），用于研究 TeraScale 2/3 在 Windows 上的命令提交 | 研究工具，不是驱动；不能直接加速任何东西 | **解释了 terakan Windows 演示的实现机制**：官方 Catalyst KMD + 用户态 D3DKMT 提交，而非自研 KMD |
| `iliyahaddad/WDDM-2.0-Driver-For-ATI-AMD-Series-Radeon-HD5000` | HD 5730 (Juniper) 的 WDDM 2.0 研究型 KMD，Phase 3 有 CP ring 代码但默认关闭 | 目标 DID 是 0x68C0，不是 0x675B；README 明确"未完成硬件验证" | 不可用；成熟度低于 `radeon-windows` |
| `CL0utM4N/TerascaleRed` | macOS Lilu 插件，复用 Apple 的 TeraScale 驱动 | 仅 macOS，Phase 0，尚不能工作 | 与本机无关 |
| `rrika/hello_evergreen` | Rust 示例：通过 Linux `radeon` ioctl 直接提交 PM4 画矩形 | 仅 Linux；证明最小用户态提交路径 | 思路与 Catanalyst 对应，但平台是 Linux |
| `d0d0-the-bird/mesa-r600-native-fence` | Mesa r600 的 Linux 补丁（Chrome 掉帧修复） | 仅 Linux，且只改 fence | 与 Windows / LLM 无关 |
| `ToolGits/Clover` | 复兴的 Gallium3D Clover OpenCL 实现 | Linux Mesa 组件 | 再次印证：OpenCL 1.x 老卡路线在 Linux 生态，不在 Windows |

### 7.3 关键负面证据（别人已经替我们试过）

`relic` 仓库内 `caicos_inference/llama.cpp/docs/backend/CAICOS.md` 记录了一台 **Caicos XT（DEV_6778，1 GB，OpenCL 1.2，无 fp16、无 SVM、单次分配上限 512 MB）** 的完整实验：

1. Windows 上能编译 `ggml-opencl` 与 `llama-cli`；
2. 运行 `--list-devices` 直接被拒：
   `ggml_opencl: OpenCL C 2.0 or above is required; device reports 1.2`
3. 结论原文："That is a backend port, not a CMake flag."（需要重写后端，不是改编译选项）

这与我方此前的崩溃现象同源：官方 llama.cpp 的 OpenCL 后端假设 OpenCL C 2.0+ 与 FP16，Turks 两者都没有。

### 7.4 为什么"就算跑通"也救不了 LLM（硬件算术）

| 指标 | HD 7670 (Turks, 6 CU) | Ryzen 7 3700X (8C/16T) |
|---|---|---|
| FP32 算力 | ≈ 0.62 TFLOPS（480 lane × 2 × 650 MHz） | ≈ 1 TFLOPS 级（AVX2 FMA） |
| 显存/内存带宽 | 2 GB VRAM；按此前探测的 32-bit 位宽，理论约 6 GB/s 量级；我方 1-bit GEMV 实测 ≈ 3 GB/s | DDR4 双通道 ≈ 40–50 GB/s |
| 量化支持 | **无 FP16、无 int8 dot、无 dp4a**；Q4 权重必须先反量化成 f32 | AVX2 原生 int8 dot / VNNI 级路径（llama.cpp 已用） |
| 容量 | 单次分配上限 512 MB，2 GB 总量 | 31.9 GB 可用 |

结论：这张卡在**带宽、算力、量化指令、容量**四项上全部落后于 CPU；把层卸载到 GPU 只会更慢。
`relic` 的意义是"证明这类卡有软件愿意支持"，不是"证明它能加速 30B 模型"。

### 7.5 本轮最终判定

- **全网（GitHub/GitLab/Gitee/Codeberg）没有**：Turks 的 Windows Vulkan ICD 二进制、可用的 Windows TeraScale 计算栈、或能在 2 GB 内跑赢 CPU 的 LLM 后端。
- **有**：Linux 侧 terakan/Clover/hello_evergreen 的真实代码；Windows 侧 `radeon-windows`（KMD 未完成）与 `Catanalyst`（机制验证）；LLM 侧 `relic` / `nipegun`（为老卡写的 OpenCL 1.2 后端，均未在 TeraScale 验证）。
- **不变**：本地大模型继续走 CPU；显卡只做显示与小型 D3D11/OpenCL 计算。

---

## 八、实战：真的在 Turks 上跑通了 GGUF（2026-12-02）

### 8.1 构建（`relic` 是开源项目，不是我们自研）

本机没有 MSVC / clang / gcc，故下载便携 MinGW-w64 16.2.0，并用
`gendef` + `dlltool` 从 `C:\Windows\System32\OpenCL.dll` 生成 `OpenCL.lib`；
Khronos 头文件取自 relic 仓库自带的 `caicos_inference/llama.cpp/opencl-headers`。

- 源码：`relic/\`（已打两处本地补丁：
  `CMakeLists.txt` 用 `src/server_stub.cpp` 替换 POSIX socket 的 `src/server.cpp`）
- 工具链：`<MINGW>\bin`
- 导入库：`build/opencl/OpenCL.lib`
- 产物：`build/\relic.exe`、`relic_test.exe`

### 8.2 Mock 自测（无 GGUF，不装驱动、不碰内核）—— 全部 PASS

```
Platform: AMD Accelerated Parallel Processing
  Device 0: Turks (GPU)
  Device 1: Turks (GPU)
  OpenCL C: OpenCL C 1.2   FP16: no
  Global mem: 2048 MB   Max alloc: 512 MB   Compute units: 6
PASS: OpenCL initialized
rms_norm_f32 / matmul_f32 / matmul_f32_nt / rope_f32 / softmax_f32 /
silu_f32 / add_f32 / mul_f32 / copy_f32 / fill_f32  -> 全部 OK
matmul / add / rms_norm / Qwen3.5 forward pass / planner / pinned pool /
layer-by-layer numerical verification -> 全部 PASS
=== All tests PASSED ===
```

原始输出：`<WORK>\relic_test_out.txt`。
**这证明 relic 的纯 f32 OpenCL 1.2 kernel 能在 Turks 上编译、提交、执行且数值正确。**

### 8.3 合成 GEMV 吞吐（无模型）

`<WORK>\bench_gemv.exe`（N=4096, K=4096, 20 次）：

| 路径 | 耗时 | 有效带宽 |
|---|---|---|
| GPU `gemv_f32_nt` | 10.43 ms | **6.44 GB/s** |
| GPU `gemv_q4_0` | 4.80 ms | 1.97 GB/s |
| GPU `gemv_q8_0` | 4.18 ms | **4.27 GB/s** |
| CPU f32（单线程） | 12.66 ms | 5.30 GB/s |

### 8.4 真实模型（SmolLM2-135M-Instruct，Q4_0 / Q8_0）—— 跑通，无崩溃

模型：`<WORK>\smollm2-135m-{q4_0,q8_0}.gguf`；
prompt `Hello, my name is`，`-n 16 -t 0`，完全 GPU 驻留（30/30 层）。

| 配置 | Prompt | 生成 | 输出 |
|---|---|---|---|
| Q4_0 + GPU | 8.46 tok/s | **6.71 tok/s** | `Emily Wilson. I'm a 100000000` |
| Q8_0 + GPU | 8.57 tok/s | **6.89 tok/s** | `Emily, and I'm thrilled to be here today...` |
| Q4_0 + 强制 CPU（同一引擎） | 8.41 tok/s | **6.53 tok/s** | 与 GPU 一致 |

原始输出：`relic_gpu_out.txt` / `relic_gpu_q8_out.txt` / `relic_cpu_out.txt`。

### 8.5 判定

1. **“不可能”已经实现**：HD 7670 / Turks 可以用纯 OpenCL 1.2 的第三方运行时
   加载真实 GGUF 并完全在 GPU 上生成文本，且没有 TDR / 花屏 / 蓝屏。
   关键原因是 relic 主动避开 llama.cpp 的 OpenCL C 2.0 + FP16 假设，并遵守 512 MB 单次分配上限。
2. **但没有加速**：GPU 6.7–6.9 tok/s，同一引擎 CPU 6.5 tok/s，几乎相同。
   Q8 kernel 的合成吞吐是 Q4 的 2.2 倍，端到端却只快 2.7%，说明瓶颈不在 GEMV 带宽，
   而在**每层大量小 kernel 的提交开销**（30 层 × 多个 kernel / token）。
3. 这不改变 30B 的结论：135M 模型 92/145 MB 能装下，30B Q4 约 18 GB 装不下；
   而且 relic 的 CPU 路径本身不是 llama.cpp 的 AVX2 优化路径，不能拿 6.5 tok/s 与
   `llama-server` 的 9–10 tok/s 直接比较。
4. 若要再提速，需要改架构（融合 kernel / 减少每 token 提交次数），不是换量化或改编译选项。
