# Astra TW Launcher for Windows

[繁體中文](README.md) · **English**

**[Download model (36.08 GB)](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF/resolve/main/Astra-TW-v2-Q4_K_M.gguf)** · **[Download Windows launcher](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip)** · [Release notes and ZIP checksum](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/tag/v1.2.0)

Run Astra locally on Windows with a browser or Claude Code. This community build uses the Astra v2 recipe and Q4_K_M quantization. **Already have the GGUF?** Download only the new ZIP. Extract it to a fresh folder. The launcher does not update itself. Version 1.2.0 keeps the same weights and five original presets.

## v1.2.0 · Choose a launch file

**Keep your GGUF.** Extract the entire [Windows ZIP](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip) and double-click one file.

| File | Use |
|---|---|
| `Start-Vision.cmd` | Browser chat with images. On first use the launcher downloads and verifies a separate 903 MB BF16 projector. Attach a PNG or JPEG and ask a question. |
| `Start-Live.cmd` | Adaptive text chat in the browser without the projector. |
| `Start-Astra.cmd` | Original five fixed presets for Claude Code or browser chat. |

Live and Vision are experimental. Use a single NVIDIA GPU with at least 40 GiB available system RAM and 7.75 GiB free VRAM at default settings. All 40 routed expert layers use host RAM. Vision encoding runs on CPU. The controller serializes requests and resizes the expert cache between requests by reloading the backend at a stable local URL. It targets 2 GiB of headroom. Engine caches reset on reload. After five minutes without requests the model unloads until the next request. Keep chat history on the client. Press Enter in the terminal to stop.

**Scope**　Both synthetic images passed code, shape, color and order checks ignoring case. One output changed capitalization. Complex documents, PDF input and Claude Code image handling remain unverified. Use only on a trusted computer. [Images, results and limitations](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/v1.2.0/benchmarks/live)

**Credits**　[anerjy’s setup script](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/setup.sh) inspired the memory tiers and projector pairing. Their [memory patch](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/engine/splash-1.9.2-m1-swiftm1.2.patch) builds on [paperniuk’s Splash](https://github.com/paperniuk/splash). The projector is distributed by [ukisai](https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/blob/660ec6cb76afef682697c24d03c331ee2d9c0d05/mmproj-BF16.gguf). We use [chang416’s Astra recipe](https://github.com/chang416/Qwen4-Max-Astra) and [llama.cpp](https://github.com/ggml-org/llama.cpp/tree/b13385). Our Windows controller and tests are independent. We do not distribute Splash or anerjy’s quantized weights.

## Which preset should I use in Start-Astra.cmd?

For a first chat, double-click `Start-Astra.cmd`, choose **2** for the browser and **3** for balanced document Q&A. Choose **4** instead if other apps need GPU memory. Pressing Enter at both prompts selects local Claude Code and preset 1.

| Second prompt | Expert cache MiB | CPU MoE layers | Batch / microbatch | MTP limit | Tokens/s | Peak VRAM GiB |
|---|---:|---:|---:|---:|---:|---:|
| **3 Balanced** | 1536 | 40 | 17408 / 17408 | off | 3,050.75 | 8.90 |
| **4 Low VRAM** | 512 | 40 | 17408 / 17408 | off | **3,042.87** | **8.10** |
| 1 Long documents (default) | 3072 | 40 | 8192 / 8192 | off | 2,141.58 | 8.94 |
| 2 JSON | 5120 | 40 | 2048 / 512 | 3 | 133.76 | 9.81 |
| 5 Fast JSON (experimental) | 7168 | 40 | 2048 / 128 | 6 | **213.90** | 11.25 |

Long-document results measure **reading** 16,676 input tokens. JSON results measure **writing** 200 regular records. Compare rows within each task. Presets 1 and 2 use earlier repeat runs, 3 uses a single run, and 4 and 5 use median speed and maximum sampled VRAM across three runs. VRAM includes background apps. Preset 5 can leave less than 1 GiB free on a 12 GB card.

**Time to a complete answer** averaged 6.65 seconds on Balanced and 7.38 on Low VRAM across six Traditional Chinese questions. Both got the destination and box count right but missed a 30-minute delay and miscalculated a refund. Check dates and amounts against the source. This small sample cannot establish equal quality.

## Install and start

1. Use Windows x64 with an NVIDIA GPU and a CUDA 12.4 compatible driver. We tested Windows 10, RTX 4070 SUPER 12 GB and 64 GB RAM. Minimum requirements are unknown. Allow 45 GB for the model and another 4 GB on the system drive.
2. Save the GGUF wherever you have space. Right-click the ZIP, select **Extract All**, and keep `Start-Astra.cmd` and `Astra.ps1` together. You do not need Python.
3. Double-click `Start-Astra.cmd`. At the first prompt, **1** uses [native Claude Code](https://code.claude.com/docs/en/setup) and **2** opens a browser. Choose a preset from the table at the second prompt. Claude Code users then select a workspace. Start with an empty folder and review tool permissions.
4. If prompted, select `Astra-TW-v2-Q4_K_M.gguf`. The launcher checks its own folder, the saved location and Downloads. First launch verifies the model and downloads about 782 MB of [llama.cpp b13385](https://github.com/ggml-org/llama.cpp/releases/tag/b13385) and CUDA files. Claude Code also needs a pinned chat template. Allow several minutes for verification.
5. Keep the terminal open. Ask “What is twelve times seven? Reply with digits only.” Expect **84**. In browser mode, open the local URL printed in the terminal if the tab does not open. Press Enter in the terminal to stop the server. In Claude Code, use `/exit`. Stop the server before changing presets.

## Troubleshooting and privacy

- **Only two presets or Chinese-only menus?** Open the newly extracted copy. If a script is missing, extract the entire ZIP again. If unsigned scripts are blocked, keep your security settings and use the [manual guide](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF/blob/main/README.en.md).
- **Missing Claude executable?** Check `claude.exe --version` in a fresh terminal. A standalone npm wrapper is insufficient. You can always choose browser mode.
- **Download failed?** Retry to resume. If the transfer fails repeatedly, close the launcher and remove only the matching incomplete `.partial` file under `%LOCALAPPDATA%\AstraTW-Launcher`. A model size or hash mismatch requires the exact GGUF linked above.
- **Out of memory?** Close other models and GPU-heavy apps, then try 4. Check `server.log` in the cache folder. Remove private paths, prompts and credentials before [filing an issue](https://github.com/lucifiel0121/Astra-TW-Launcher/issues).
- The server listens on loopback only, using a port that can change at each launch. Browser mode has no password. Use it on a trusted computer. Claude Code gets a temporary local key and runs with `--bare --strict-mcp-config`. The launcher leaves other Claude windows alone. Claude Code and external tools can still connect to the internet.
- The launcher verifies downloaded assets by SHA-256. After the first model check it uses path, size and modification time to decide whether to verify again. No GitHub or Hugging Face token is required.

## Check the installation

From PowerShell in the extracted folder, run one command at a time. The first sends a short arithmetic question through Claude Code. The second checks server readiness only. Both stop the server afterward.

~~~powershell
.\Start-Astra.cmd -Check -Client Claude -Preset Balanced
.\Start-Astra.cmd -Check -Client Browser -Preset Lite
~~~

Presets 1–5 map to `Long`, `JSON`, `Balanced`, `Lite` and `FastJSON`. The 17,408-token context is shared by the prompt, conversation, tool descriptions and output.

## How close are we to upstream?

| Task | Upstream v2 | 90% target | R3 median | Relative speed | Peak VRAM |
|---|---:|---:|---:|---:|---:|
| 16K prefill | 3,962 | 3,565.80 | **3,102.87** | 78.3% | 10.37 GiB |
| JSON generation | 237.2 | 213.48 | **213.90** | 90.2% | 11.25 GiB |

The [R3 experiment](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/main/benchmarks/r3) used three trials. Fast JSON matched all 200 records on every run. Two runs passed the speed target, but the mean of 213.44 tokens/s fell just short. The R3 prefill preset is a manual reference. The [R4 comparison](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/main/benchmarks/r4) moved five more layers of experts into system memory. Against the same-round R3 retest, peak VRAM dropped from 10.56 to 8.10 GiB and reading time changed from 5.38 to 5.48 seconds. The prefill target remains unmet. Hardware and engines differ, so these ratios cannot measure model quality.

[Full English model card and manual setup](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF/blob/main/README.en.md) · [Apache 2.0 license](LICENSE)

Community project. Thanks to chang416, the model and adapter authors and llama.cpp contributors. The engine, model and Claude Code have their own terms.
