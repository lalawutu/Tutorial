# GitHub Actions 與 Netlify 自動部署完整操作手冊

本手冊記錄《南排灣語極速街機》（Paiwan Arcade）如何透過 **GitHub Actions** 與 **Netlify** 實現「每次推送程式碼（`git push`）即自動建置 Godot 4 Web 網頁版並上線發布」的完整流程，並提供終端機指令、權限設定與常見排錯說明。

---

## 快速目錄
1. [架構概覽](#1-架構概覽)
2. [本地 Git 操作與 Personal Access Token (PAT)](#2-本地-git-操作與-personal-access-token-pat)
3. [Netlify 憑證取得](#3-netlify-憑證取得)
4. [GitHub Repository Secrets 設定](#4-github-repository-secrets-設定)
5. [GitHub Actions 工作流程檔解析](#5-github-actions-工作流程檔解析)
6. [最省事的替代方案：Netlify Drop 拖曳發布](#6-最省事的替代方案netlify-drop-拖曳發布)
7. [常見錯誤與排除經驗 (FAQ)](#7-常見錯誤與排除經驗-faq)

---

## 1. 架構概覽

```mermaid
flowchart LR
    A["本機開發者<br/>(git push origin main)"] --> B["GitHub 儲存庫<br/>(lalawutu/Tutorial)"]
    B --> C["GitHub Actions CI/CD<br/>(Ubuntu Runner)"]
    subgraph CI ["CI 自動建置管線"]
        C --> D["下載 Godot 4.7.2 Headless"]
        D --> E["安裝 Web 匯出範本 (Templates)"]
        E --> F["執行匯出：godot --export-release Web"]
        F --> G["產出 HTML5 / Wasm 於 build/web/"]
    end
    G --> H["Netlify 部署 Action<br/>(nwtgck/actions-netlify)"]
    H --> I["Netlify 雲端上線<br/>(CDN + COOP/COEP Headers)"]
```

---

## 2. 本地 Git 操作與 Personal Access Token (PAT)

### 2.1 為什麼需要 Personal Access Token (PAT)？
GitHub 早已**停止支援使用個人密碼**進行終端機 `git push` 操作。當終端機提示輸入密碼時，必須填入具備正確權限的 **Personal Access Token**。

### 2.2 申請 GitHub PAT 步驟
1. 開啟 GitHub，點擊右上角頭像 ➔ **Settings**。
2. 畫面左側選單滑到最底部，點選 **Developer settings**。
3. 選擇 **Personal access tokens** ➔ **Tokens (classic)**。
4. 點擊 **Generate new token** ➔ **Generate new token (classic)**。
5. 設定 Token 名稱（Note），例如：`Mac-Mini-Godot-Deploy`。
6. **重要勾選權限（Scopes）**：
   - [x] **`repo`**（勾選最上方完整 repo 權限，包含存取私有/公開儲存庫、提交程式碼）
   - [x] **`workflow`**（**關鍵必勾！** 否則 push 包含 `.github/workflows/` 的工作流時會被拒絕 `remote rejected: without 'workflow' scope`）
7. 點擊下方綠色按鈕 **Generate token**。
8. **複製並妥善保存 Token**（只會顯示這一次，格式類似 `ghp_xxxxxxxxxxxx`）。

### 2.3 本地終端機推動指令
請確認終端機路徑位於專案資料夾內（避免在 `~` 家目錄下執行）：

```bash
# 1. 確保切換至遊戲專案目錄
cd ~/paiwan-arcade

# 2. 檢查目前異動狀態
git status

# 3. 將異動加入暫存區
git add .

# 4. 建立提交
git commit -m "feat: 更新遊戲功能與設定"

# 5. 推送至遠端 GitHub main 分支
git push origin main
```
> **提示**：終端機提示 `Username` 時請輸入 GitHub 帳號（例如 `lalawutu`），提示 `Password` 時請貼上剛剛複製的 **PAT Token**。

---

## 3. Netlify 憑證取得

要讓 GitHub Actions 自動將編譯好的網頁推送到 Netlify，需要兩組敏感憑證：

### 3.1 取得 NETLIFY_AUTH_TOKEN（個人存取權限標記）
1. 登入 [Netlify 控制台](https://app.netlify.com/)。
2. 點擊右上角個人頭像 ➔ **User settings**。
3. 左側選擇 **Applications** ➔ **OAuth**。
4. 在 **Personal access tokens** 區塊點選 **New access token**。
5. 輸入描述（例如 `github-actions-arcade-deploy`），點擊 **Generate token**。
6. 複製該 Token（字串類似 `nfp_xxxxxxxxxxxxxxxx`）。

### 3.2 取得 NETLIFY_SITE_ID（網站唯一 ID）
1. 在 Netlify 首頁點入你的目標站台（例如 `magnificent-babka-9c0679`）。
2. 點擊頂部分頁 **Site configuration**（或 **Site settings**）。
3. 在 **Site details** 區塊中，找到 **Site ID**（格式如 `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`）。
4. 點擊複製按鈕。

---

## 4. GitHub Repository Secrets 設定

將兩組憑證安全地存放於 GitHub，供 Actions 自動取用，避免密碼明文外洩：

1. 開啟你的 GitHub 專案頁面：`https://github.com/lalawutu/Tutorial`。
2. 點擊上方工具列 **Settings** ➔ 左側選單 **Secrets and variables** ➔ **Actions**。
3. 點選綠色按鈕 **New repository secret**：
   - **Secret 1**：
     - Name: `NETLIFY_AUTH_TOKEN`
     - Secret: 貼上 Netlify 個人 Access Token (`nfp_...`)
     - 點擊 **Add secret**
   - **Secret 2**：
     - Name: `NETLIFY_SITE_ID`
     - Secret: 貼上 Netlify 站台 Site ID (`xxxxxxxx-...`)
     - 點擊 **Add secret**

---

## 5. GitHub Actions 工作流程檔解析

專案中的工作流程檔位於 [.github/workflows/deploy-netlify.yml](file:///Users/lalawu/paiwan-arcade/.github/workflows/deploy-netlify.yml)。

### 完整核心工作步驟：
```yaml
name: Deploy Godot 4 Web to Netlify

on:
  push:
    branches:
      - main
  workflow_dispatch: # 支援手動從 GitHub 網頁觸發

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest

    steps:
      - name: 檢出程式碼
        uses: actions/checkout@v4
        with:
          lfs: true

      - name: 下載與安裝 Godot 4.7.2 Headless
        run: |
          GODOT_VERSION="4.7.2.stable"
          wget -q https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip
          unzip -q Godot_v${GODOT_VERSION}_linux.x86_64.zip
          sudo mv Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot
          chmod +x /usr/local/bin/godot

      - name: 安裝 Godot 匯出範本 (Export Templates)
        run: |
          GODOT_VERSION="4.7.2.stable"
          TEMPLATES_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}"
          mkdir -p "$TEMPLATES_DIR"
          wget -q https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz
          unzip -q Godot_v${GODOT_VERSION}_export_templates.tpz
          mv templates/* "$TEMPLATES_DIR/"

      - name: 匯出 Godot Web 靜態檔案
        run: |
          mkdir -p build/web
          godot --headless --export-release "Web" build/web/index.html

      - name: 部署至 Netlify
        uses: nwtgck/actions-netlify@v3.0
        with:
          publish-dir: './build/web'
          production-branch: main
          github-token: ${{ secrets.GITHUB_TOKEN }}
          deploy-message: "Deploy from GitHub Actions (${{ github.sha }})"
          enable-pull-request-comment: false
          enable-commit-comment: false
          overwrites-pull-request-comment: false
        env:
          NETLIFY_AUTH_TOKEN: ${{ secrets.NETLIFY_AUTH_TOKEN }}
          NETLIFY_SITE_ID: ${{ secrets.NETLIFY_SITE_ID }}
```

---

## 6. 最省事的替代方案：Netlify Drop 拖曳發布

如果你不想設定 Token 或暫時遇到 CI 錯誤，本機已經配置好 Godot 匯出環境：

1. **本機一鍵產出 Web 檔案**：
   在終端機執行：
   ```bash
   cd ~/paiwan-arcade
   /Applications/Godot.app/Contents/MacOS/Godot --headless --export-release "Web" build/web/index.html
   ```
2. **使用 Netlify Drop**：
   - 打開瀏覽器訪問 [Netlify Drop 頁面](https://app.netlify.com/drop)。
   - 打開 Finder，切換到 `~/paiwan-arcade/build/`。
   - 將整個 **`web` 資料夾**直接拖拉到瀏覽器視窗中。
   - 數秒內即可自動上線完成！

---

## 7. 常見錯誤與排除經驗 (FAQ)

### Q1: 為什麼執行 `git add .` 時出現大量 `Operation not permitted`？
- **原因**：終端機當前的目錄位於 `~`（使用者根目錄 `/Users/lalawu`），`git add .` 試圖將整台電腦的相片庫、Library 系統保護資料夾加入版控。
- **解決方法**：先在根目錄執行 `cd ~ && git reset` 清空誤加入的暫存，然後務必先 `cd ~/paiwan-arcade` 進入專案目錄，才執行 `git add .`。

### Q2: 為什麼 push 時出現 `remote rejected: without 'workflow' scope`？
- **原因**：專案包含 `.github/workflows/` 資料夾，GitHub 為了安全性，要求 Push Token 必須額外擁有 `workflow` 授權。
- **解決方法**：至 GitHub ➔ Settings ➔ Developer settings ➔ Personal access tokens ➔ 編輯該 Token ➔ 勾選 **`workflow`** 並儲存。

### Q3: 網頁版上線後中文字變成方塊框（Tofu / 豆腐塊）？
- **原因**：Godot WebAssembly 運行在瀏覽器沙盒中，無法讀取作業系統的系統字型（如 `PingFang TC`）。
- **解決方法**：專案內已打包開源 [NotoSansTC.ttf](file:///Users/lalawu/paiwan-arcade/assets/fonts/NotoSansTC.ttf) 並在 [app_theme.tres](file:///Users/lalawu/paiwan-arcade/assets/theme/app_theme.tres) 設為全域字型。

### Q4: 網頁版上線後 Emoji（⭐, 🏆, 🔥, ⚡）變成 16 進位代碼框（如 `[2B 50]`, `[1F 464]`）？
- **原因**：`NotoSansTC.ttf` 僅包含中英文字形，不含向量 Emoji。
- **解決方法**：專案內已引入 [NotoEmoji.ttf](file:///Users/lalawu/paiwan-arcade/assets/fonts/NotoEmoji.ttf)，並利用 Godot 的 `FontVariation` 機制將 Emoji 字型設為 Fallback 字型，完美解決圖示缺漏。
