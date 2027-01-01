# Astra TW Launcher｜在 Windows 上跑繁中 AI

**繁體中文** · [English guide](README.en.md) · [Download Windows ZIP](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip)

用瀏覽器或 Claude Code 在自己的電腦上執行 **Qwen4 Max Astra TW v2**。原啟動方式支援文字，可以聊天、寫作、摘要和整理資料。啟動器會準備推論引擎，不用安裝 Python 或手動貼指令。

**[啟動器 v1.2.0 下載與更新說明](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/tag/v1.2.0)**　已有模型只要下載新版 `Astra-TW-Windows.zip`，解壓到新資料夾後依用途選擇啟動檔。不用重抓 36 GB 模型。舊版不會自動更新。

## v1.2.0 · 先選啟動方式

 [下載 ZIP](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip) 後全部解壓，雙擊其中一個檔案。

| 啟動檔 | 用途 |
|---|---|
| `Start-Vision.cmd` | 看圖與文字問答。首次另下載並核對約 903 MB 的 BF16 視覺模組。開啟聊天頁後附上 PNG 或 JPEG 再提問。 |
| `Start-Live.cmd` | 動態顯存的純文字瀏覽器模式，免下載視覺檔。 |
| `Start-Astra.cmd` | 原本的 Claude Code 或瀏覽器五組固定設定。 |

新模式為單張 NVIDIA 顯卡的實驗功能，啟動前至少要有 40 GiB 可用 RAM，預設至少 7.75 GiB 可用顯存。以主記憶體存放 40 層專家，視覺編碼也交給 CPU。每次只服務一個請求，空檔依剩餘顯存調整快取，目標保留 2 GiB。切換時重載後端，網址維持不變，推論快取會清空。閒置約五分鐘釋放模型，下次請求需重新載入。請保留聊天歷史，按終端機 Enter 停止。

**測試範圍**　兩張合成圖的代碼、形狀、顏色與順序都辨識成功，其中一次英文大小寫不同。尚未驗證複雜文件、PDF 或 Claude Code 看圖。僅限信任的本機使用。[測試圖片、數據與限制](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/v1.2.0/benchmarks/live)

**來源與貢獻**　[anerjy 的整合腳本](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/setup.sh)提供記憶體分級和視覺模組搭配的參考。其 [記憶體修改](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/engine/splash-1.9.2-m1-swiftm1.2.patch)基於 [paperniuk 的 Splash](https://github.com/paperniuk/splash)。視覺檔來自 [ukisai 的 GGUF 倉庫](https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/blob/660ec6cb76afef682697c24d03c331ee2d9c0d05/mmproj-BF16.gguf)。本專案沿用 [chang416 的 Astra 配方](https://github.com/chang416/Qwen4-Max-Astra)和 [llama.cpp](https://github.com/ggml-org/llama.cpp/tree/b13385)，自行實作 Windows 調度與測試，未打包 Splash 或 anerjy 的量化權重。

## Start-Astra.cmd 固定設定與實測對照（Best practices）

**第二題選 3 做長文問答，想留顯存給瀏覽器就選 4。** 選 1、2 可沿用舊版設定。產生大量規律 JSON 才考慮 5，12 GB 顯卡可能只剩不到 1 GiB 可用。

| 第二題選項 | 專家快取 MiB | CPU 專家層數 | 批次 / 微批次 | 多字預測上限 | 速度 tokens/s | 全機顯存 GiB |
|---|---:|---:|---:|---:|---:|---:|
| **3 長文平衡** | 1536 | 40 | 17408 / 17408 | 關 | 3,050.75 | 8.90 |
| **4 長文省顯存** | 512 | 40 | 17408 / 17408 | 關 | **3,042.87** | **8.10** |
| 1 長文原預設 | 3072 | 40 | 8192 / 8192 | 關 | 2,141.58 | 8.94 |
| 2 JSON 原設定 | 5120 | 40 | 2048 / 512 | 3 | 133.76 | 9.81 |
| 5 JSON 加速（實驗） | 7168 | 40 | 2048 / 128 | 6 | **213.90** | 11.25 |

長文看讀入 16,676 tokens 的速度，JSON 看生成 200 筆資料的速度。1、2 取舊版複測，3 取前輪單次，4、5 各取三輪速度中位數和最高顯存取樣值。RTX 4070 SUPER 12 GB、64 GB RAM，全機顯存包含背景程式，最低需求未測。

**省下多少？** 同一份文件，R3 長文複測 3,102.15 tokens/s、10.56 GiB。選 4 將 35 層改為 40 層專家放在主記憶體，顯存少用 2.46 GiB，讀入約 5.48 秒，達作者 v2.0 的 76.8%。[本輪對照與長文品質檢查](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/main/benchmarks/r4)

**回答要等多久？** 六題繁中長文從讀入到答完，選 3 平均 6.65 秒，選 4 平均 7.38 秒。兩組都答對交貨地和箱數，也都漏掉延後半小時的通知、算錯餘額。這六題未見明顯新增錯誤，仍需核對時間和金額。

**手動套用**　自行調校時，固定 `-c 17408`，依表由左至右替換 `--moe-cache-mib`、`--n-cpu-moe`、`-b`、`-ub`。JSON 另加 `--spec-type draft-mtp --spec-draft-n-max N`，將 N 換成表內上限。長文省略這兩個預測參數。每次只用一列。

### 前輪 R3 與原作者 v2.0 對照

R3 長文僅供手動對照，R3 JSON 已收錄為選項 5。三次完整回測取中位數，單位為 tokens/s。

| 測題 | 原作者 v2.0 | 90% 目標 | 本機 R3 | 達原作者速度 | 全機顯存峰值 |
|---|---:|---:|---:|---:|---:|
| 16K 長文讀入 | 3,962 | 3,565.80 | **3,102.87** | 78.3% | 10.37 GiB |
| 200 筆 JSON 生成 | 237.2 | 213.48 | **213.90** | 90.2% | 11.25 GiB |

JSON 三輪中有兩輪超過門檻，平均 213.44 tokens/s，略低於目標。長文讀入仍未達標。

讀入最快的設定不一定最早交出完整答案。六題繁中長文中，R3 平均讀入 4.78 秒，加上生成共 6.89 秒，平衡組共 6.65 秒。JSON 的 200 筆全對僅限固定格式測題。

長文加大微批次後，整份測題可一次讀入。JSON 則增加常用專家的快取，讓模型一次預測並驗證更多片段。作者使用 RTX 5060 和 Basalt，本機使用 llama.cpp，兩邊的速度只能當參考。

[查看逐輪數據、調校過程與長文原始回答](https://github.com/lucifiel0121/Astra-TW-Launcher/tree/main/benchmarks/r3)

## 快速開始

**第一次只想聊天？** 下載下方兩個檔案，解壓縮啟動器，雙擊 `Start-Astra.cmd`。第一題輸入 **2** 並按 Enter，第二題直接按 **Enter**。瀏覽器會在模型載入後開啟。

## 下載前先看

- **電腦**：Windows x64、NVIDIA 顯卡與支援 CUDA 12.4 的驅動。實測使用 Windows 10、RTX 4070 SUPER 12 GB 和 64 GB 主記憶體。尚未驗證最低配備。
- **空間**：模型所在磁碟建議預留 45 GB，系統碟另留 4 GB 給引擎與快取。
- **網路**：第一次啟動會下載約 782 MB 的引擎檔案。只用瀏覽器可以略過 Claude Code 安裝。

## 第一步　下載兩個檔案

| 下載 | 下載後怎麼做 |
|---|---|
| [模型 GGUF（36.08 GB）](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF/resolve/main/Astra-TW-v2-Q4_K_M.gguf) | 已有 `Astra-TW-v2-Q4_K_M.gguf` 就跳過。模型可以留在原本的磁碟。 |
| [Windows 啟動器 ZIP](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip) | 按右鍵選「全部解壓縮」。打開解壓後的資料夾，讓 `Start-Astra.cmd` 和 `Astra.ps1` 留在一起。 |

若要核對啟動器 ZIP 的 SHA-256，請看[版本說明](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest)。

## 第二步　雙擊 Start-Astra.cmd

黑色視窗會依序問兩題。每次輸入數字後按 Enter，直接按 Enter 會選 **1**。

1. 第一題選介面。選 **1** 用 Claude Code，選 **2** 用瀏覽器。
2. 第二題選頁首表格的用途。讀報告建議 **3**，同時開很多程式試 **4**。只看到兩個用途表示開到舊版。

- **選 Claude Code**：先安裝 [Windows 原生版 Claude Code](https://code.claude.com/docs/en/setup)。選完兩題後，指定允許它操作的工作資料夾。第一次建議選空白資料夾，再逐次確認工具要求的權限。
- **看到選檔視窗**：選第一步下載的 `.gguf` 檔。啟動器會記住位置。若已自動找到模型，就不會跳出選檔視窗。

## 第三步　試問一句話

首次驗證整個模型可能需要幾分鐘。等視窗顯示「本機服務」和網址，請保持視窗開啟。

> 十二乘七是多少？只回答數字。

看到 **84** 表示這次問答成功。五種設定共用同一個模型，想換設定時先停止服務，再重新雙擊啟動器。

| 介面 | 在哪裡輸入問題 | 怎麼停止並釋放記憶體 |
|---|---|---|
| 瀏覽器 | 自動開啟的聊天頁。沒開啟時，複製黑色視窗裡這次的 `http://127.0.0.1:…` 網址到瀏覽器。 | 回黑色視窗按 Enter。只關網頁，模型仍會運行。 |
| Claude Code | 終端的對話輸入列 | 輸入 `/exit` 並按 Enter。 |

## 卡在哪一步？

| 看到的情況 | 可以怎麼做 |
|---|---|
| 找不到 `Astra.ps1` | 確認已「全部解壓縮」，從解壓後的資料夾開啟。 |
| Windows 禁止執行腳本 | 這是未簽署的腳本。請保留安全設定，改用 [Hugging Face 的 Windows 手動啟動說明](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF#windows-手動啟動) 或請管理員審核。 |
| 找不到 `claude.exe` | 重新啟動，第一題選 **2**。若要用 Claude Code，請確認新終端能執行 `claude.exe --version`。只有 npm 的 `claude.cmd` 無法供此版使用。 |
| 模型大小或 SHA-256 不符 | 先等下載完成，確認選的是表格中的 Q4_K_M 檔。其他同名衍生版本無法通過校驗。 |
| 引擎下載中斷 | 檢查網路和磁碟空間後重開，啟動器會嘗試續傳。若伺服器拒絕續傳，關閉啟動器，在下方快取資料夾中只移除對應的 `.partial` 暫存檔再試。 |
| 載入失敗或顯存不足 | 關閉遊戲和其他模型，一次只開一個啟動器。若曾強制關閉視窗，請先確認對應的 `llama-server` 已退出。也能到模型頁改用手動省顯存設定 `eco`。 |

在檔案總管網址列貼上 `%LOCALAPPDATA%\AstraTW-Launcher` 可找到快取和 `server.log`。若要[回報問題](https://github.com/lucifiel0121/Astra-TW-Launcher/issues)，請附顯卡、記憶體、選項與錯誤訊息，先遮住私人路徑、對話及金鑰。

## 實測結果與進階說明

| 原版選項 1、2 | 實測結果 | 全機顯存峰值 |
|---|---|---|
| 長文件 | 讀入 16,676 tokens 約 **7.79 秒** | 8.94–8.99 GiB |
| JSON | 每秒生成 **132–134 tokens**，複測 200 筆全部符合題目 | 9.81–9.93 GiB |

Token 是模型處理文字的片段。第一列量的是讀入時間，第二列量的是寫出速度。數據來自 llama.cpp 測題，未包含啟動或工具操作時間。想看繁中散文、其他推論設定或重製步驟，請看 [Hugging Face 完整模型說明](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF)。其中 `eco` 和 `fast` 是額外的手動設定。

<details>
<summary>本機連線、下載來源與隱私</summary>

- 啟動器依序尋找同資料夾、上次選擇的位置和使用者的 Downloads 資料夾。第一次用 SHA-256 核對模型，日後依路徑、大小和修改時間決定是否重驗。
- 啟動器使用 Windows PowerShell 5.1 和系統的 curl.exe，從 [llama.cpp b13385](https://github.com/ggml-org/llama.cpp/releases/tag/b13385) 取得引擎及 CUDA 執行檔。Claude Code 模式另下載[固定版本的聊天範本](https://huggingface.co/OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic/tree/957ef262b83d3512d6b193741c1046c667105d21/tokenizer-compat)並關閉思考。下載檔通過 SHA-256 校驗後才使用。
- 模型推論在本機執行。伺服器只監聽 127.0.0.1，連接埠每次可能不同。瀏覽器模式沒有密碼，請只在信任的電腦上使用。
- Claude Code 模式使用臨時本機金鑰和 `--bare --strict-mcp-config`。啟動器不改寫其他 Claude 視窗的設定，也不需要 GitHub 或 Hugging Face 權杖。Claude Code 本身及外部工具仍可能連網。

</details>

<details>
<summary>推論參數與 PowerShell 自我測試</summary>

測試使用 Claude Code 2.1.212。五組的上下文都是 17,408 tokens，由輸入、歷史訊息、工具說明和回答共用。

命令列 `-Preset` 依選項 1 至 5 分別為 `Long`、`JSON`、`Balanced`、`Lite`、`FastJSON`。

在解壓縮資料夾開啟 PowerShell，擇一執行。第一條會透過 Claude Code 問算術題，預期得到 84。第二條只檢查伺服器是否就緒。測試後服務會停止。

~~~powershell
.\Start-Astra.cmd -Check -Client Claude -Preset Long
.\Start-Astra.cmd -Check -Client Browser -Preset JSON
~~~

</details>

## 來源與授權

本專案為非官方社群啟動器，採 [Apache-2.0](LICENSE)。模型權重、第三方引擎與 Claude Code 需分別取得，各自遵循原授權及使用條款。感謝 [chang416 的 Astra 配方](https://github.com/chang416/Qwen4-Max-Astra)、[llama.cpp](https://github.com/ggml-org/llama.cpp) 與所有上游貢獻者。
