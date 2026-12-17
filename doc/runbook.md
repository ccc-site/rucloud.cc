# 維運手冊

所有 `scripts/*.sh` 都在**自己的電腦**上執行，經 SSH（金鑰 `secret/service_ed25519`）操作主機的 `service` 帳號。主機上的位置：

| 主機 | 容器裡 | 內容 |
|---|---|---|
| `~/rucloud.cc` | — | 這個 repo 的 clone；在這裡執行 `docker compose` |
| `~/rucloud` | `/srv/rucloud`（唯讀） | rucloud repo 的 clone：設定檔應用的程式碼 |
| `~/state` | `/data` | 所有資料 |
| `~/secrets` | `/secrets`（唯讀） | 設定檔應用的密鑰檔（`*.env`，權限 600） |

## 日常

```bash
scripts/status.sh          # 容器、記憶體、磁碟、每個網站的 HTTPS 回應
scripts/logs.sh            # rucloud 最近的 log；-f 持續看；加應用名稱看那個應用
```

健康的樣子：容器 `Up … (healthy)`、每個網站 `200`、可用記憶體 200 MB 以上、磁碟用量 80% 以下。

## 部署

### 上傳的網站（rupm、ccc、webportal，或新的網站）

```bash
scripts/upload-site.sh <資料夾> [名稱]     # → https://<名稱>.rucloud.cc/
```

* 資料夾有 wrangler 設定就照原樣部署；只有靜態檔案（`index.html`）就自動當成純靜態網站。
* 新增或更新都不停機、資料保留；第一次會申請 HTTPS 憑證（最多等一分鐘）。
* 名稱撞到 `rucloud.toml` 裡的應用會拒絕（不會蓋掉）。
* rupm 用它自己 repo 的 `./deploy.sh`（見 [sites.md](sites.md)）。

回到上一版：

```bash
scripts/ssh.sh 'docker exec -e RUCLOUD_ADMIN_TOKEN="$(cat ~/state/admin-token)" rucloud rucloud rollback <名稱> --admin http://127.0.0.1:8799'
```

### 設定檔的應用，或這個 repo 的設定

1. 改 rucloud repo 的 `examples/` / `apps/`，或這個 repo 的 `rucloud.toml` / `docker-compose.yml` / `Dockerfile`。
2. commit，請使用者 push（兩個 repo 都要 push 到 GitHub，主機是從 GitHub `git pull`）。
3. `scripts/deploy.sh`：主機拉下最新版、檢查設定、重開容器（中斷十幾秒）、跑 `status.sh`。

純靜態檔案的修改（例如 portal 的 HTML）其實不必重開：`scripts/ssh.sh 'cd ~/rucloud && git pull --ff-only'` 就生效。

### 密鑰

* 設定檔的應用：密鑰檔在主機的 `~/secrets/<應用>.env`。改法：`scripts/ssh.sh` 登入後編輯（保持權限 600），再 `docker compose restart`。
* 上傳的網站：`scripts/put-secrets.sh <應用> secret/<檔案>.env [名稱...]`（值不會印出來，應用自動重新載入）。
* 改完執行 `scripts/backup-secrets.sh`，把主機上的密鑰備份到 `secret/server-backup/`。

## 升級 rucloud

rucloud 的版本寫在 `docker-compose.yml`（`RUCLOUD_VERSION` 的預設值，兩處）與 `Dockerfile`（`ARG RUCLOUD_VERSION`）。

1. 確認 [Releases](https://github.com/ccc-claude-opus/rucloud/releases) 有那個版本，且有 `x86_64-unknown-linux-musl` 的檔案。
2. 先看 rucloud 的 CHANGELOG 有沒有要改設定的地方（`rucloud.toml` 不接受不認識的欄位）。
3. 三處都改成新版本，commit，請使用者 push。
4. `scripts/deploy.sh`：會重建映像（下載新的執行檔）再重開。
5. 有問題就把版本改回去，再部署一次。舊的映像 `rucloud-cc:<舊版本>` 還在主機上，可以直接用：`scripts/ssh.sh 'cd ~/rucloud.cc && RUCLOUD_VERSION=<舊版本> docker compose up -d'`。

清掉不用的舊映像：`scripts/ssh.sh 'docker image prune -f'`。

## 出問題時

| 症狀 | 先看 | 常見原因與處理 |
|---|---|---|
| 所有網站都連不上 | `scripts/status.sh`、`scripts/logs.sh` | 容器停了：`scripts/ssh.sh 'cd ~/rucloud.cc && docker compose up -d'`。主機本身掛了：請使用者到 Linode 後台重開 |
| 某個網站 502 / 500 | `scripts/logs.sh <應用>` | Worker 程式錯誤或啟動失敗（log 會寫原因，例如「找不到應用資料夾」= `rucloud.toml` 的路徑和 rucloud repo 對不上） |
| 憑證錯誤 / 新網域連不上 HTTPS | `scripts/logs.sh` 裡的 `ACME` | DNS 沒指到主機、Cloudflare 被改成 Proxied、Let's Encrypt 的數量上限（同網域每週約 50 張；失敗後 10 分鐘內不重試） |
| 越來越慢、應用一直重開 | `scripts/status.sh` 的記憶體 | 記憶體不夠：少開幾個應用、減少 `instances`；app-builder 產生的 `gen-*` 太多時調低 `[dynamic] max_apps` |
| 磁碟快滿 | `scripts/ssh.sh 'du -sh ~/state/* \| sort -h \| tail'` | 各應用的 log 有上限；Docker 的舊映像可以 `docker image prune -f`；系統層的清理（journal、apt）要 root |
| `git pull` 失敗 | 主機上的 repo 被改過 | 主機上不要直接改 repo；`git status` 看是什麼，必要時 `git checkout -- <檔案>` |

## 需要 root 的事（交給使用者）

`service` 沒有 root。下面這些要寫好指令請使用者執行（`ssh root@139.162.90.34`）：

* 系統更新、重開機：`apt upgrade -y && reboot`（容器會自動起來，`restart: unless-stopped`）。
* 安裝套件、改防火牆、改 Docker 本身的設定。
* 系統層的磁碟清理：`journalctl --vacuum-size=200M`、`apt clean`。

## 從 systemd 改成 docker compose（已經做過）

2026-12 以前，rucloud 是 systemd 服務（`/etc/systemd/system/rucloud.service`，設定在 `~/rucloud.toml`）。改成 docker compose 用的是 `scripts/migrate-to-docker.sh`（root，一次性）：

```bash
ssh root@139.162.90.34 'bash -s' < scripts/migrate-to-docker.sh
```

舊的 systemd 服務停用但還在，萬一要退回：

```bash
ssh root@139.162.90.34 "su - service -c 'cd ~/rucloud.cc && docker compose down' && systemctl enable --now rucloud"
```

舊的設定檔 `~/rucloud.toml`（主機上的路徑）在那之後不再使用，只是留著備查。

## 災難復原（主機整台壞掉）

**注意：資料（`~/state`）目前沒有異地備份。** rucloud 有持續複寫（`[replicate]`，送到 Cloudflare R2 等 S3 相容儲存），建議開啟；需要使用者建立 R2 的存取金鑰，放進主機的 `~/secrets/` 後在 `rucloud.toml` 設定。

重建一台新主機：

1. 使用者：開新的 Ubuntu 主機，DNS 改指到新 IP；用 root 建立帳號 `service`、加入 `docker` 群組、放入 `secret/service_ed25519.pub` 到 `~service/.ssh/authorized_keys`、安裝 `docker.io docker-compose-v2 git`。
2. 以 service：`git clone https://github.com/ccc-claude-opus/rucloud ~/rucloud`、`git clone https://github.com/ccc-site/rucloud.cc ~/rucloud.cc`。
3. 還原密鑰：把 `secret/server-backup/secrets.tgz` 傳上去，在 `~` 解開（得到 `~/secrets/*.env`、`~/state/admin-token`、`~/state/*/secrets.json`）。
4. 有 `[replicate]` 的話：`rucloud replica restore` 還原資料；沒有的話資料從空的開始。
5. `cd ~/rucloud.cc && docker compose up -d --build`，再把上傳的網站重新部署一次（見 [sites.md](sites.md)）。
