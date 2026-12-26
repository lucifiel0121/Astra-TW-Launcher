# Astra TW Launcher

在 Windows 上用 Claude Code 或瀏覽器操作本機的 **Qwen4 Max Astra TW v2 Q4_K_M**。使用同一個模型，可選長文讀入或 JSON 輸出。啟動器會準備 llama.cpp、尋找模型並設定本機連線。無須安裝 Python。

## 先下載兩個檔案

1. [下載模型 GGUF（36.08 GB）](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF/resolve/main/Astra-TW-v2-Q4_K_M.gguf)。已有這份模型就跳過，不必搬動檔案。
2. [下載 Windows 啟動器 ZIP](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/latest/download/Astra-TW-Windows.zip)。選「全部解壓縮」，雙擊 **Start-Astra.cmd**，讓它和 Astra.ps1 留在同一資料夾。

**第一次使用**：先選介面，再選用途。直接按兩次 Enter 會使用 Claude Code 和長文件設定。還沒安裝 [Claude Code 原生 Windows 版](https://code.claude.com/docs/en/setup) 的人，第一題請按 **2**，用瀏覽器即可。啟動器不會幫你安裝 Claude Code 或顯卡驅動。

| 畫面 | 按 1（預設） | 按 2 |
|---|---|---|
| 用哪個介面？ | Claude Code 本機版 | 本機網頁聊天 |
| 要做什麼？ | 讀長文件 | 產生大量規律 JSON |

Claude Code 模式會請你選工作資料夾。第一次建議選空白資料夾，確認工具要求的權限後再允許讀寫。啟動器依序尋找同資料夾、上次選擇的位置、使用者的 Downloads 資料夾，找不到就會請你選模型。只支援上方指定的 GGUF。

等模型載入後可試問「十二乘七是多少？只回答數字」。Claude Code 輸入 /exit 結束，瀏覽器模式回到終端按 Enter 停止。若直接關掉終端，請確認工作管理員中對應的 llama-server 已經退出。

## 這台電腦適合嗎？

測試環境為 Windows 10 x64、RTX 4070 SUPER 12 GB、64 GB RAM、Claude Code 2.1.212。需要支援 CUDA 12.4 的 NVIDIA 驅動、Windows PowerShell 5.1、系統內建 curl.exe 及可執行本機腳本的環境。其他硬體未驗證。建議模型所在磁碟先預留 45 GB，系統碟另留 4 GB 供引擎與快取使用。

| 設定 | 專家快取 | 批次 / 微批次 | 實測 |
|---|---:|---:|---|
| 長文件 | 3 GiB | 8192 / 8192 | 讀入 16,676 tokens 約 7.79 秒 |
| JSON | 5 GiB | 2048 / 512 | MTP 預測上限 3，生成約 132–134 tokens/s |

兩組都用 17,408 tokens 上下文，輸入、對話歷史、工具說明和輸出共用。速度來自 llama.cpp 原生測題，未包含 Claude Code 或網頁操作時間。兩種數字分別衡量讀和寫。詳見[模型頁、完整測試和手動啟動指令](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF)。

## 第一次啟動會做什麼？

- 先用 SHA-256 核對模型。讀完整個大檔可能要幾分鐘，之後以路徑、大小和最後修改時間辨識是否需要重新驗證。
- 從 [llama.cpp b13385](https://github.com/ggml-org/llama.cpp/releases/tag/b13385) 下載兩個官方 Windows CUDA 12.4 ZIP（合計約 782 MB）。Claude Code 模式另從 [Hugging Face 固定版本](https://huggingface.co/OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic/tree/957ef262b83d3512d6b193741c1046c667105d21/tokenizer-compat) 下載聊天範本並關閉思考。下載檔均有固定 SHA-256，校驗通過才使用。
- 檔案、上次選擇的模型位置和伺服器日誌保存在 `%LOCALAPPDATA%\AstraTW-Launcher`。啟動器不需要 GitHub 或 Hugging Face 權杖。請勿公開未檢查的日誌。
- llama-server 只監聽 127.0.0.1 的動態連接埠。瀏覽器模式不設密碼，請只在信任的電腦使用。Claude Code 模式使用臨時本機金鑰，以 `--bare --strict-mcp-config` 啟動，設定只存在這次啟動的程序內。不會改寫其他 Claude 視窗的預設服務。模型推論在本機進行，外部工具與 Claude Code 自身仍可能使用網路。

## 遇到問題

- 若 Windows 或組織原則禁止執行未簽署的腳本，請勿關閉安全防護。可以改用模型頁的手動指令，或請管理員審核。下載 ZIP 若直接在壓縮檔內雙擊也可能找不到腳本。
- 如果下載中斷，檢查磁碟空間和連線後重開，啟動器會嘗試續傳。如果伺服器拒絕續傳，可在快取目錄移除未完成的 .partial 檔後重試。若顯存不足，關閉其他模型或遊戲，或改用模型頁較小批次的省顯存設定。一次開一個啟動器。
- 若出現找不到 claude.exe，請先確認能在新的終端執行 claude.exe --version。僅有 npm 的 claude.cmd 不適用這個版本。
- 進階測試可在解壓縮資料夾開啟 PowerShell，執行下列命令。Claude 測試會送出一個算術問題，預期回覆 84，隨後停止服務。Browser 測試只檢查伺服器是否就緒。

~~~powershell
.\Start-Astra.cmd -Check -Client Claude -Preset Long
.\Start-Astra.cmd -Check -Client Browser -Preset JSON
~~~

## 來源與授權

本專案為非官方社群啟動器，採 Apache-2.0。未打包權重、第三方引擎、Claude Code 或憑證，各自遵循其原授權及使用條款。感謝 [chang416 的 Astra 配方](https://github.com/chang416/Qwen4-Max-Astra)、[llama.cpp](https://github.com/ggml-org/llama.cpp) 與所有上游貢獻者。
