---
name: godot-web-deploy
description: "Godot 4 Web 專案匯出、中文字型與 Emoji Fallback 配置，以及透過 GitHub Actions 自動部署至 Netlify 的標準流程"
---

# Godot 4 Web 專案部署與跨平台字型技能 (Skill)

當你需要為 Godot 4 專案建置 Web 網頁版、解決瀏覽器中文字/Emoji 缺字豆腐塊、配置 COOP/COEP 安全標頭，或建立 GitHub Actions + Netlify 自動發布管線時，請參考本技能指南。

---

## 技能工作步驟

### 步驟 1：字型與主題 Fallback 設置（杜絕 Web 豆腐塊）
WebAssembly 執行於瀏覽器沙盒中，無法存取主機系統字型。若要同時支援中文字與 Emoji：

1. 下載必要字型至專案：
   - CJK 字型：`res://assets/fonts/NotoSansTC.ttf`
   - Emoji 字型：`res://assets/fonts/NotoEmoji.ttf`
2. 建立 `FontVariation` 主題資產（例如 `res://assets/theme/app_theme.tres`）：
   ```gdscript
   # 核心結構
   base_font = ExtResource("res://assets/fonts/NotoSansTC.ttf")
   fallbacks = [ExtResource("res://assets/fonts/NotoEmoji.ttf")]
   ```
3. 在 `project.godot` 登錄全域主題：
   ```ini
   [gui]
   theme/custom="res://assets/theme/app_theme.tres"
   ```

---

### 步驟 2：配置 Web 匯出預設檔 (`export_presets.cfg`)
在專案根目錄確認 `export_presets.cfg` 具備 Web 匯出範本：
```ini
[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="build/web/index.html"

[preset.0.options]
html/export_icon=true
html/canvas_resize_policy=2
threads/thread_model=0 # 單執行緒以確保最強跨瀏覽器相容性
progressive_web_app/enabled=false
```

---

### 步驟 3：配置 Netlify 雲端標頭 (`netlify.toml` / `_headers`)
Godot 4 網頁端執行需要隔離標頭：
```toml
# netlify.toml
[build]
  publish = "build/web"

[[headers]]
  for = "/*"
  [headers.values]
    Cross-Origin-Opener-Policy = "same-origin"
    Cross-Origin-Embedder-Policy = "require-corp"
    Access-Control-Allow-Origin = "*"
```
同時可在 `build/web/_headers` 放置備份：
```http
/*
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  Access-Control-Allow-Origin: *
```

---

### 步驟 4：建立 GitHub Actions CI/CD (`.github/workflows/deploy-netlify.yml`)
在專案建立自動建置腳本，包含：
1. 檢出程式碼（`actions/checkout@v4`）。
2. 下載指定版本 Godot Headless Linux 與對應的 `export_templates`。
3. 執行 headless 匯出：`godot --headless --export-release "Web" build/web/index.html`。
4. 使用 `nwtgck/actions-netlify@v3.0` 發布，傳入 `secrets.NETLIFY_AUTH_TOKEN` 與 `secrets.NETLIFY_SITE_ID`。

---

### 步驟 5：本地備案快速發布（Netlify Drop）
若暫時不想配置 GitHub Secrets，可於本機執行匯出後直接手動拖曳：
```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --export-release "Web" build/web/index.html
```
匯出完成後將 `build/web` 資料夾拖曳至 [Netlify Drop 網頁](https://app.netlify.com/drop) 即可。
