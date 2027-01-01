# Live & Vision · v1.2.0

Windows 10 x64 · RTX 4070 SUPER 12 GB · 64 GB RAM · llama.cpp b13385 · Astra TW v2 Q4_K_M

## 看圖實測 / Vision checks

兩張合成圖使用相同的英文問題，未將預期答案放入問題。下表是經 Live 入口呼叫本機聊天 API 的結果，計時為伺服器讀入加生成，不含啟動。只有兩例，無法代表一般 OCR 正確率。

We asked the same question for each image without supplying the answers. Times cover server prefill and generation through the Live endpoint, excluding startup. These two examples do not measure general OCR accuracy.

> Read the code at the bottom exactly. List each shape and color from left to right. Reply in English.

| Input | Model output | Time |
|---|---|---:|
| [KITE 482](scene0.png) | kite 482 · red circle, blue square, green square | 4.02 s |
| [MOSS 731](scene1.png) | MOSS 731 · Blue square, green circle, red square | 4.10 s |

忽略大小寫為 2/2，保留大小寫為 1/2。另以 1,024 MiB 快取直連後端，兩張大小寫皆正確。未測多頁 PDF、繁中小字或相片。
Both codes matched ignoring case, one matched exactly. The direct backend test at 1,024 MiB matched both exactly. No tests of multi-page PDFs, small Traditional Chinese print or photos.

## 顯存調度 / Memory management

- 讀入時使用 GPU 運算空間，生成時 llama.cpp 能借用其中一部分給專家快取。Live 額外在請求空檔檢查顯存，不會在生成途中縮放已配置的快取。
- 預設每三秒空檔檢查。啟動二十秒後，若連續三次低於 1,792 MiB 就降級。升級需至少十次高於 3,200 MiB，距上次調整超過一分鐘。快取分 1,536、1,024、512 MiB，最後一級維持 512 MiB 並將微批次從 17,408 降到 8,192。仍不足則停止後端，後續請求再嘗試。
- 受控壓力測試使可用顯存降至 1,688 MiB，快取從 1,536 降為 1,024 MiB。重載約 8 秒，服務網址維持相同。測試透過客戶端重送對話歷史，沒有保留引擎 KV 快取。
- 視覺閒置測試把逾時縮短至 18 秒。可用顯存從 2,845 回升至 11,012 MiB，重新送出串流問題後為 2,872 MiB。預設閒置逾時為 300 秒，背景請求可能延後休眠。

Live checks free VRAM between requests every three seconds. Three low readings below 1,792 MiB after the first 20 seconds trigger a smaller plan. An upgrade requires ten readings above 3,200 MiB and more than a minute since the last change. The tiers are 1,536 / 1,024 / 512 MiB, then 512 MiB with an 8,192 microbatch. llama.cpp also borrows compute buffer space during decoding. The controller cannot resize mid-generation.

A controlled pressure test brought free VRAM to 1,688 MiB. The cache dropped from 1,536 to 1,024 MiB. The backend reloaded in about eight seconds at the same local URL. Clients must resend history. With an 18-second idle timeout for testing, Vision freed about 8 GiB and answered a streaming question after waking. Default idle timeout is 300 seconds. Background requests may prevent sleep.

另一次測試從 512 MiB 開始。釋放外部負載後可用顯存為 3,535 MiB，約一分鐘後快取自動升至 1,024 MiB。重載約六秒，使用同一網址問十二乘七，得到 84。

A separate recovery run started at 512 MiB. Releasing the test load left 3,535 MiB free. After about one minute the cache grew to 1,024 MiB. The reload took about six seconds and the same endpoint answered 12 × 7 correctly.

## 使用限制 / Limits

僅限可信任的本機。瀏覽器入口只監聽 IPv4 loopback，沒有使用者密碼，一次處理一個請求，上限 32 MiB。若載入時資源不足，關閉其他程式再試。用 Enter 正常結束，強制關閉視窗可能留下後端。Windows HTTP 接聽權限受限時可使用原版固定模式。勿在不信任的多使用者主機啟動。
Use only on a trusted computer. The browser endpoint binds to IPv4 loopback without user authentication. One request at a time, 32 MiB per request. Close other applications if loading fails. Press Enter to exit normally. Force-closing may leave a worker running. If Windows restricts local HTTP listeners, use fixed mode.

## 來源 / Credits

**來源與貢獻**　[anerjy 的整合腳本](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/setup.sh)提供記憶體分級和視覺模組搭配的參考。其 [記憶體修改](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/engine/splash-1.9.2-m1-swiftm1.2.patch)基於 [paperniuk 的 Splash](https://github.com/paperniuk/splash)。視覺檔來自 [ukisai 的 GGUF 倉庫](https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/blob/660ec6cb76afef682697c24d03c331ee2d9c0d05/mmproj-BF16.gguf)。本專案沿用 [chang416 的 Astra 配方](https://github.com/chang416/Qwen4-Max-Astra)和 [llama.cpp](https://github.com/ggml-org/llama.cpp/tree/b13385)，自行實作 Windows 調度與測試，未打包 Splash 或 anerjy 的量化權重。

**Credits**　[anerjy’s setup script](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/setup.sh) inspired the memory tiers and projector pairing. Their [memory patch](https://huggingface.co/anerjy/Swift-Qwen4-35B-A3B-Heretic-IQ3_S-GGUF/blob/8b58b76f1a18638c7f99680022b096996e3e8766/engine/splash-1.9.2-m1-swiftm1.2.patch) builds on [paperniuk’s Splash](https://github.com/paperniuk/splash). The projector is distributed by [ukisai](https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/blob/660ec6cb76afef682697c24d03c331ee2d9c0d05/mmproj-BF16.gguf). We use [chang416’s Astra recipe](https://github.com/chang416/Qwen4-Max-Astra) and [llama.cpp](https://github.com/ggml-org/llama.cpp/tree/b13385). Our Windows controller and tests are independent. We do not distribute Splash or anerjy’s quantized weights.

Projector SHA-256 · `1cc9c43b7d4eaa61d72849cd96ea6c9d3728ddaf4b021ef5cb5a0afe010e013c`
