# Godot 4 Web 跨平台部署與網頁匯出規則

本規則適用於本專案（及所有衍生 Godot 4 遊戲）在進行 Web (HTML5/WebAssembly) 匯出與雲端伺服器（Netlify / Cloudflare / GitHub Pages）發布時的技術規範。

---

## 1. 跨平台字型沙盒原則（嚴禁使用 SystemFont）
- **現象**：在 macOS 或 Windows 開發時直接使用 `SystemFont`（如 PingFang TC、Microsoft JhengHei），本機執行正常，但匯出成 Web 後，因瀏覽器沙盒無法調用客戶端作業系統字型，導致所有非 ASCII 文字與圖示變成方塊框（Tofu / 豆腐塊）。
- **規範**：
  1. 遊戲內所有文字必須使用打包在專案內部的向量字型檔（`res://assets/fonts/*.ttf` 或 `*.otf`）。
  2. 中文字型應搭配向量 Emoji 字型：建立 `FontVariation`，將 CJK 字型設為主字型，並在 `fallbacks` 中掛載 `NotoEmoji.ttf`，確保文字與符號（⭐, 🏆, 🔥, ⚡）皆能正常渲染。
  3. 必須在 `project.godot` 的 `gui/theme/custom` 指定全域主題（如 `res://assets/theme/app_theme.tres`），避免個別控制項遺漏字型設定。

---

## 2. 瀏覽器安全標頭 (COOP & COEP) 規則
- **現象**：Godot 4 的 WebAssembly 與音訊處理機制高度仰賴 `SharedArrayBuffer`，若缺少跨來源安全隔離標頭，網頁將在加載時報錯崩潰或無法發聲。
- **規範**：
  伺服器設定檔（如 `netlify.toml` 或 `_headers`）必須包含以下兩條 HTTP 標頭：
  ```http
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  ```
  在未配置此標頭的靜態空間中，需在 `export_presets.cfg` 的 Web 範本中開啟相容性模式（單執行緒執行）。

---

## 3. Web 網路通訊邊界規則
- **規範**：
  1. 瀏覽器端**無法直接建立原始 TCP / UDP Socket**（例如 Godot 的標準 ENetMultiplayerPeer 走 raw UDP 會在 Web 被瀏覽器封鎖）。
  2. 若要讓 Web 版本支援多人對抗，必須走 **WebSocket (`WebSocketMultiplayerPeer`)** 或 **WebRTC** 通訊。
  3. 本專案採用的「主機端運行 HTTP+WebSocket 伺服器，手機掃 QR Code 瀏覽器連入搶答」模式完全相容，因手機瀏覽器是作為 WebSocket 客戶端連線。

---

## 4. 自動化 CI/CD 匯出規範
- **規範**：
  1. GitHub Actions 中的 Godot Headless 版本必須與本地開發使用的 Godot 版本與 Export Templates 嚴格一致（目前統一為 `4.7.2.stable`）。
  2. GitHub Personal Access Token 必須啟用 `repo` 與 `workflow` 雙權限，防止推送 `.github/workflows/` 時遭拒絕。
  3. 部署憑證（`NETLIFY_AUTH_TOKEN` 與 `NETLIFY_SITE_ID`）嚴禁寫死在程式碼或工作流程中，必須存放於 GitHub Repository Secrets。
