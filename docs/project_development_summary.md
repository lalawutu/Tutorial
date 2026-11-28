# 《南排灣語極速街機》專案開發與對話歷程全紀錄

本文檔整理自 2026 年底《南排灣語極速街機》（Paiwan Arcade）從無到有的完整研發對話、架構設計決策、問題診斷與解決方案，供後續維護、擴充與教學重現參考。

---

## 一、專案目標與核心原則

### 1. 核心願景
打造一款結合**南排灣語（Pinayuanan）**單詞聽音快選與極速填空的雙人/雙主題 2D 街機遊戲。
- **第 2 課〈賽跑〉**：操場三跑道競速，搭配渦輪加速、超車動態鏡頭與終點衝線。
- **第 3 課〈豐收〉**：金黃稻浪割稻競賽，搭配揮鐮斬擊波、割稻飛濺粒子與滿載打穀機。

### 2. 絕對不可違背之開發規範（遵循 `.agent/rules/godot-rules.md`）
1. **引擎版本**：嚴格使用 Godot 4.x GDScript 語法（`@export`、`@onready`、`Tween`、`GPUParticles2D`），禁止混用已淘汰的 Godot 3 語法。
2. **族語拼寫零更動**：嚴格保留 `data/` 內 CSV 的排灣族語原始拼寫、大小寫規範與喉塞音符號（`'`），絕不自行更動。
3. **音檔零延遲本機化**：先寫腳本將雲端 MP3 批次下載至 `res://assets/audio/`，遊戲運行一律載入本機音檔，杜絕網路延遲。
4. **手感先行、素材可抽換**：使用向量幾何與程式碼繪製（`_draw()`、`ColorRect`、`Polygon2D`），輔以 Tween 彈跳與粒子動效，方便日後無痛抽換美術插畫。
5. **正向非懲罰回饋**：答錯時禁止使用紅色「X」或刺耳音效，改採溫和左右搖晃並自動重播語音，提供二次機會。
6. **生態獎勵中文稱號**：結算稱號一律採用台灣本土物種生態譬喻（如「如台灣黑熊般勇猛」）。

---

## 二、關鍵架構與系統演進

### 1. 語料與題庫管線 (Vocabulary Pipeline)
- 來源 CSV：[data/vocabulary.csv](file:///Users/lalawu/paiwan-arcade/data/vocabulary.csv)
- 下載腳本：[scripts/download_audio.py](file:///Users/lalawu/paiwan-arcade/scripts/download_audio.py)
- 解析管理器：[scripts/vocabulary_manager.gd](file:///Users/lalawu/paiwan-arcade/scripts/vocabulary_manager.gd)
  - 自動依課次（第 2 課 / 第 3 課）分類單字與片語。
  - 支援「聽音快選（4選1）」與「極速填空（缺字填空）」兩種題型產生器。

### 2. AI 虛擬對手系統 (AI Opponents)
- 程式檔：[scripts/ai_opponent_manager.gd](file:///Users/lalawu/paiwan-arcade/scripts/ai_opponent_manager.gd)
- 角色設定：
  - **Kapi**（排灣族常見男性名）：穩健型對手。
  - **Kuliu**（排灣族常見男性名）：速度型爆發對手。
- 三階難度參數：
  - **簡單 (Easy)**：反應時間 2.2~3.5 秒，正確率 65%。
  - **中等 (Medium)**：反應時間 1.2~2.0 秒，正確率 85%。
  - **困難 (Hard)**：反應時間 0.6~1.2 秒，正確率 96%。
- 模擬真實心律手感：加入隨機抖動（Jitter），讓 AI 呈現自然的人類作答猶豫感。

### 3. 雙軌多人聯機系統 (Dual Multiplayer Architecture)
為了滿足「平板掃碼當搶答器」與「教室電腦區網對戰」兩種場景，開發了雙軌並行架構：
1. **手機 Web 搶答器（掃 QR Code 隨掃隨玩）**：
   - 內建純 GDScript QR Code 生成器：[addons/qr_code/qr_code.gd](file:///Users/lalawu/paiwan-arcade/addons/qr_code/qr_code.gd)。
   - 輕量 HTTP 靜態伺服器（Port 8911）+ WebSocket 通訊（Port 8913）：[scripts/web_controller_server.gd](file:///Users/lalawu/paiwan-arcade/scripts/web_controller_server.gd)。
   - 專屬手機端觸控搶答網頁：[assets/web/controller.html](file:///Users/lalawu/paiwan-arcade/assets/web/controller.html)（具備震動回饋、低延遲 WebSocket 封包）。
2. **教室區網自動探索 (LAN Auto-Discovery)**：
   - UDP 廣播燈塔機制（Port 8912）：[scripts/lan_discovery.gd](file:///Users/lalawu/paiwan-arcade/scripts/lan_discovery.gd)。
   - 主機一鍵開房廣播，學生端自動偵測並點擊加入，無需手動輸入 IP。

### 4. 教師管理後台與安全性 (Admin Security)
- 程式檔：[scripts/admin_manager.gd](file:///Users/lalawu/paiwan-arcade/scripts/admin_manager.gd)
- 預設管理員密碼：`paiwan888`。
- 採用安全 SHA-256 雜湊儲存於 `user://admin_config.cfg`，支援自訂更改密碼與單字開關。

---

## 三、部署與網頁相容性重大突破歷程

在專案上線至 Netlify 與瀏覽器 Web 運行時，我們經歷並解決了一系列關鍵難題：

### 1. 終端機 Git 權限與操作範圍迷思
- **問題**：使用者在 `~` 家目錄下執行 `git add .`，導致 macOS 出現數百行 `Operation not permitted`。
- **原因**：嘗試將系統保護的相片圖庫與 Application Support 加入 Git。
- **處置**：引導 `git reset` 清空誤加入之系統目錄，並指導嚴格在 `~/paiwan-arcade` 專案目錄下進行 Git 操作。

### 2. GitHub Personal Access Token 與 Workflow 範圍
- **問題 1**：終端機輸入 GitHub 密碼提示 `Password authentication is not supported`。
  - **解法**：建立 GitHub Personal Access Token (classic)。
- **問題 2**：`git push` 被退回 `refusing to allow PAT to update workflow without 'workflow' scope`。
  - **解法**：在 GitHub Token 權限中補勾選 **`workflow`** 權限後順利推送。

### 3. Godot 4 WebAssembly 多執行緒與安全性標頭 (COOP/COEP)
- **問題**：Godot 4 Web 匯出需要 `SharedArrayBuffer`，在沒有特製安全標頭的網頁伺服器上會黑屏無法加載。
- **處置**：
  - 於 [netlify.toml](file:///Users/lalawu/paiwan-arcade/netlify.toml) 與 [build/web/_headers](file:///Users/lalawu/paiwan-arcade/build/web/_headers) 設定：
    ```http
    Cross-Origin-Opener-Policy: same-origin
    Cross-Origin-Embedder-Policy: require-corp
    ```
  - 同時在 `export_presets.cfg` 中將 Web 執行緒設定為相容性最高的單執行緒模式。

### 4. 網頁中文字體豆腐塊（Hex Boxes）攻堅
- **問題**：上傳 Netlify 後，畫面上的中文字（如「南排灣語極速街機」、「聽音快選」）全變成 16 進位方框。
- **原因**：桌面版可以讀取 macOS 系統的 `SystemFont ("PingFang TC")`，但 WebAssembly 在瀏覽器沙盒中無法存取本機字型。
- **處置**：
  - 下載開源 **Google Noto Sans TC**（思源黑體）字型檔至 `assets/fonts/NotoSansTC.ttf`。
  - 建立全域主題設定檔 [assets/theme/app_theme.tres](file:///Users/lalawu/paiwan-arcade/assets/theme/app_theme.tres) 並套用於專案設定 `gui/theme/custom`。

### 5. 向量 Emoji 豆腐塊攻堅
- **問題**：中文正常顯示後，結算畫面的星星（⭐）、獎盃（🏆）、金銀銅牌（🥇🥈🥉）、難度圖示（🔥, ⚡）仍顯示為方框 `[2B 50]`, `[1F 464]`, `[1F 947]`。
- **原因**：`NotoSansTC.ttf` 僅支援 CJK 中英文字元，未收錄 Emoji 向量字形。
- **處置**：
  - 下載開源 **Google Noto Emoji** 字型檔至 `assets/fonts/NotoEmoji.ttf`。
  - 在 Godot 建立 `FontVariation`，將主字型設為 `NotoSansTC.ttf`，並將 `NotoEmoji.ttf` 配置在 `fallbacks` 第一順位。
  - 實現中文字與 Emoji 同時在 Web 端高解析度無損渲染。

---

## 四、專案檔案結構導覽

- **專案配置**
  - [project.godot](file:///Users/lalawu/paiwan-arcade/project.godot)：Godot 4 專案全域設定。
  - [export_presets.cfg](file:///Users/lalawu/paiwan-arcade/export_presets.cfg)：Web 與 Desktop 匯出設定檔。
  - [netlify.toml](file:///Users/lalawu/paiwan-arcade/netlify.toml)：Netlify 雲端部署與 COOP/COEP Headers 設定。
  - [.github/workflows/deploy-netlify.yml](file:///Users/lalawu/paiwan-arcade/.github/workflows/deploy-netlify.yml)：自動化 CI/CD 管線。
- **核心程式碼**
  - [scenes/main_menu.tscn](file:///Users/lalawu/paiwan-arcade/scenes/main_menu.tscn) / [scripts/main_menu.gd](file:///Users/lalawu/paiwan-arcade/scripts/main_menu.gd)：主選單與大廳。
  - [scenes/game_board.tscn](file:///Users/lalawu/paiwan-arcade/scenes/game_board.tscn) / [scripts/game_board.gd](file:///Users/lalawu/paiwan-arcade/scripts/game_board.gd)：主遊戲流程、賽跑與豐收動畫控制器。
  - [scripts/vocabulary_manager.gd](file:///Users/lalawu/paiwan-arcade/scripts/vocabulary_manager.gd)：CSV 語料與題庫生成。
  - [scripts/ai_opponent_manager.gd](file:///Users/lalawu/paiwan-arcade/scripts/ai_opponent_manager.gd)：AI 難度與擬真隨機反應系統。
  - [scripts/web_controller_server.gd](file:///Users/lalawu/paiwan-arcade/scripts/web_controller_server.gd)：手機 QR Code 搶答伺服器。
  - [scripts/lan_discovery.gd](file:///Users/lalawu/paiwan-arcade/scripts/lan_discovery.gd)：區網 UDP 自動探索廣播。
- **資產與外觀**
  - [assets/theme/app_theme.tres](file:///Users/lalawu/paiwan-arcade/assets/theme/app_theme.tres)：含中文字與 Emoji Fallback 的跨平台主題。
  - [assets/fonts/NotoSansTC.ttf](file:///Users/lalawu/paiwan-arcade/assets/fonts/NotoSansTC.ttf)：Google 思源黑體。
  - [assets/fonts/NotoEmoji.ttf](file:///Users/lalawu/paiwan-arcade/assets/fonts/NotoEmoji.ttf)：Google 向量 Emoji。
  - [assets/audio/](file:///Users/lalawu/paiwan-arcade/assets/audio/)：排灣語本機發音音檔。
