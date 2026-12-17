# 維護 rucloud.cc：給 AI 的指南

這個 repo 是 **https://rucloud.cc/ 這台主機的部署與維運設定**。網站的程式碼不在這裡（見 [doc/sites.md](doc/sites.md)），這裡只有「怎麼把它們跑起來、怎麼維護」。

## 一分鐘看懂

```mermaid
flowchart LR
  subgraph 你的電腦
    R["這個 repo<br/>scripts/*.sh"]
    S["secret/<br/>SSH 金鑰（不進版控）"]
  end
  subgraph "Linode 主機 139.162.90.34（帳號 service）"
    C["~/rucloud.cc<br/>這個 repo 的 clone"]
    D["docker compose<br/>容器 rucloud"]
    SRC["~/rucloud<br/>rucloud repo：examples/、apps/"]
    ST[("~/state<br/>所有資料、憑證、上傳的網站")]
    SE["~/secrets<br/>各應用的密鑰檔"]
  end
  R -- "SSH（金鑰在 secret/）" --> C
  C --> D
  SRC -- 唯讀 --> D
  SE -- 唯讀 --> D
  D <--> ST
  U["使用者"] -- "https://*.rucloud.cc" --> D
```

* 主機：Linode，Ubuntu 24.04，**1 GB 記憶體**，IP `139.162.90.34`。只用帳號 `service`（沒有 root 權限，但在 `docker` 群組裡）。
* 網域：`rucloud.cc`，DNS 在 Cloudflare：`rucloud.cc` 與 `*.rucloud.cc` 的 A 記錄指到主機，**DNS only（灰色雲朵，不要開 Proxied）**。
* 執行：`~/rucloud.cc` 的 `docker compose`，一個容器 `rucloud`（[rucloud](https://github.com/ccc-claude-opus/rucloud) 平台：Rust 核心 + Node.js 跑 Cloudflare Workers 相容的應用）。
* HTTPS：rucloud 自己向 Let's Encrypt 申請（TLS-ALPN-01，每個網域一張，第一次有人連線時才申請），憑證存在 `~/state/acme/`。

## 開始之前

1. **SSH 金鑰**：`secret/service_ed25519`（不在 git 裡，要向使用者拿；或用 `RUCLOUD_SSH_KEY` 指定）。測試：`scripts/ssh.sh 'whoami'` 應該印出 `service`。
2. **rucloud repo**：`scripts/upload-site.sh`、`scripts/put-secrets.sh` 會呼叫它的 `deploy/` 腳本。預設在 `../../rust/rucloud`，不在那裡就用 `RUCLOUD_DIR` 指定。
3. **本機要有**：`ssh`、`curl`、`python3`；部署網站還要 `rucloud`（`cargo install rucloud`）。

## 常用操作

| 要做什麼 | 指令 |
|---|---|
| 看整體狀況（容器、記憶體、磁碟、每個網站） | `scripts/status.sh` |
| 看 log | `scripts/logs.sh`（rucloud）、`scripts/logs.sh -f`（持續看）、`scripts/logs.sh rupm`（某個應用） |
| 登入主機 | `scripts/ssh.sh`，或 `scripts/ssh.sh '<指令>'` |
| 部署 / 更新一個網站（`https://<名稱>.rucloud.cc/`） | `scripts/upload-site.sh <資料夾> [名稱]` |
| 設定某個應用的密鑰 | `scripts/put-secrets.sh <應用> secret/<檔案>.env [名稱...]` |
| 改了 `rucloud.toml` / `docker-compose.yml` / `Dockerfile`，或 rucloud repo 的 `examples/`、`apps/` | commit、請使用者 push，然後 `scripts/deploy.sh` |
| 升級 rucloud | 見 [doc/runbook.md](doc/runbook.md#升級-rucloud) |
| 備份主機上的密鑰到 `secret/` | `scripts/backup-secrets.sh` |

詳細步驟、出問題怎麼辦：[doc/runbook.md](doc/runbook.md)。每個網站從哪裡來、怎麼部署：[doc/sites.md](doc/sites.md)。

## 規則（一定要遵守）

* **機密只放 `secret/`**：SSH 金鑰、密鑰檔、備份都放這裡，`secret/` 已經在 `.gitignore`，**絕對不要 commit**。不要把密鑰值印在輸出、文件或 commit 訊息裡；腳本讀 token 時都不顯示。
* **你 commit，使用者 push**：不要自己 `git push`。`scripts/deploy.sh` 在主機上 `git pull`，所以要等使用者 push 之後才部署。
* **不要開 Cloudflare 的 Proxied**：會讓 Let's Encrypt 驗證失敗、憑證續不了（要開得先改成 DNS-01，見 runbook）。
* **改 rucloud.toml 的路徑時想清楚**：容器裡的路徑是 `/srv/rucloud/...`（主機的 `~/rucloud`）、`/data`（`~/state`）、`/secrets`（`~/secrets`）。rucloud repo 裡的資料夾搬家時，要在同一次部署裡改好這裡的路徑。
* **記憶體很緊（1 GB）**：每個有 Worker 的應用多一個 Node 程序（約 20～60 MB）。新增應用前先 `scripts/status.sh` 看剩多少；純靜態網站不啟動 Node，可以放心加。
* **不要動**：`~/state`（資料，刪了就沒了）、`~/secrets`（密鑰）、`~/state/acme`（憑證）。真的要清，先 `scripts/backup-secrets.sh` 並問使用者。
* **需要 root 的事**（裝套件、系統更新、重開機、改防火牆）`service` 做不到：寫好指令交給使用者執行。
* 回覆使用者一律用**繁體中文**。文件用 GitHub markdown（可以用 mermaid）。

## 這個 repo 的檔案

| 檔案 | 用途 |
|---|---|
| `docker-compose.yml` | 容器的定義：主機網路、以 service 的 uid 執行、掛載的目錄、健康檢查、log 上限 |
| `Dockerfile` | 映像：GitHub Releases 的 rucloud 執行檔（驗證 SHA-256）+ Node.js 24；不在主機上編譯 |
| `rucloud.toml` | rucloud 的設定：網域、HTTPS、各個應用（容器裡的路徑） |
| `scripts/` | 維運腳本（都在你的電腦上執行，經 SSH 操作主機） |
| `scripts/migrate-to-docker.sh` | 一次性：把主機從 systemd 改成 docker compose（要 root，2026-12 已經做過） |
| `doc/runbook.md` | 日常維護、升級、排除問題、災難復原 |
| `doc/sites.md` | 每個網站的來源 repo、部署方式、資料與密鑰 |
| `secret/` | 機密（不進版控）：`service_ed25519`（SSH 金鑰）、`server-backup/`（密鑰備份）、各應用的密鑰檔 |
