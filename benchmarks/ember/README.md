# Astra TW v2 · 渡口戰鬥 Demo 實測

在一台 RTX 4070 SUPER 12 GB 的 Windows 電腦上，以 [Launcher v1.2.0](https://github.com/lucifiel0121/Astra-TW-Launcher/releases/tag/v1.2.0) 的 Vision 模式實作一場三輪戰鬥。更新涉及啟動器和視覺模組，沿用原本的 [Q4_K_M GGUF](https://huggingface.co/ashe-li/Qwen4-Max-Astra-TW-v2-Q4_K_M-GGUF)。下列數字是一次開發過程的觀測，沒有舊版對照組。

![第二次視覺檢查的輸入](ready.png)

## 看圖與寫程式

- 站位圖 guide.png 的兩名英雄、一名敵人、左右站位、綠色區域與一個接近點，人工逐欄核對 6/6。圖上有文字提示。
- scene.png 和 ready.png 是同一戰鬥的兩次 UI 迭代。兩次都辨識出左側龍、兩人、紫色披風、右側太陽和三個指令。每張 6/6，披風顏色由人工判讀。模型先指出左下提示不易讀，再指出上方任務列字小，後續調亮並放大。這些例子不足以推估通用準確率。結果有 Markdown 圍欄，嚴格純 JSON 輸出未通過。
- 規則初稿 817 tokens，生成 57.53 tokens/s。HTML 初稿 5,790 tokens，生成 57.01 tokens/s。速度取 llama.cpp timings，未計入提示處理或修改時間。初稿存在同一輪重複結算、元素 ID 衝突和特效不可見。操作者拆解需求、回報錯誤並整合修正，Astra 產出遊戲程式。模型撰寫的測試也需修正。修正後遍歷 1,645 個路徑節點，524 條勝利與 984 條失敗路徑。這些組合包含普通及完美出手、格擋成敗，並非玩家勝率。瀏覽器另驗證勝利、失敗和重來。
- 圖像由外部圖像工具生成，透過 [Agent Sprite Forge](https://github.com/0x0funky/agent-sprite-forge/tree/e751e86cf5dfb49845c9dc6c21ac4e26e4e11c95) 規劃固定舞台、去背和 hi-bit 轉換。Astra 負責讀圖和程式開發，離線遊玩不需模型。此資料夾只收錄實測，未公開遊戲原始碼或完整開發提示。

## 重做視覺測題

用 Live.ps1 加 -Vision -NoBrowser -IdleSeconds 60，依啟動器列出的本機位址呼叫 /v1/chat/completions。單一 user 訊息，先 text 後 image_url（PNG 的 data URL），model Astra-TW-v2、temperature 0.1、seed 42、stream false。讀圖前請先核對檔案。

1. layout.txt 搭配 guide.png，max_tokens 140。
2. finalcheck.txt 搭配 scene.png，max_tokens 240，對應 scenecheck。
3. 同一問題搭配 ready.png，max_tokens 240，連續三次，對應 finalcheck、repeat1、repeat2。三次同答。各次輸出保留於對應的 -response.txt。

首次 ready.png 的 prompt_ms 加 generation_ms 為 11.706 秒。兩次完全相同的請求為 1.898 和 1.898 秒。伺服器回報 cache_n 依序為 13、669、669，prompt_n 為 660、4、4。後兩次重用前綴，不能視為重新讀取不同圖片的速度。layout 初次請求包含閒置後重載，客戶端約 44.75 秒，伺服器處理加生成約 37.43 秒。

## 記憶體與限制

- llama.cpp b13385，單請求，context 17408，40 層 CPU MoE，視覺編碼在 CPU，預留目標 2048 MiB。啟動及重載觀察到專家快取 1024、1024、1536 MiB。確認同一入口可重載，未刻意製造顯存壓力。未測固定模式、MTP、長文極限或量化前後差異。
- [results.csv](results.csv) 列出七次指定請求。每次輪詢 nvidia-smi 全卡用量和 llama-server 工作集後等待 320 ms，實際間隔見各 CSV。最高取樣值分別為 9808 MiB 和 24632 MiB。工作集含映射頁面，非全機 RAM 或獨占容量。取樣可能漏峰。
- [idle.csv](idle.csv) 為另外一次觀察，每約兩秒取樣。閒置釋放前後全卡從 9664 降到 1424 MiB，伺服器工作集從 24833 MiB 到程序退出。含其他桌面程式波動。實驗將閒置等待改為 60 秒，預設為 300 秒。
- GGUF SHA-256 f3cecc12c6a8f2dca60b99e12f731ffac33eea9708ff6986a9193abc8c9ae261
- BF16 mmproj SHA-256 1cc9c43b7d4eaa61d72849cd96ea6c9d3728ddaF4b021ef5cb5a0afe010e013c
