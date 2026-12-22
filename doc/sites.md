# rucloud.cc 上的網站

每個網站是 rucloud 的一個「應用」，網址是 `https://<名稱>.rucloud.cc/`；網域本身 `https://rucloud.cc/` 是 `rucloud.toml` 的 `[domain] root`（目前是 `portal`）。應用分三種，部署方式不同：

| 種類 | 寫在哪裡 | 怎麼部署 / 更新 |
|---|---|---|
| **設定檔的應用** | 這個 repo 的 `rucloud.toml`（`[[app]]`），程式碼在主機的 `~/rucloud`（rucloud repo） | 程式碼 push 到 rucloud repo → `scripts/deploy.sh`（主機 `git pull` 後重開容器） |
| **上傳的網站** | 主機的 `~/state/managed.json`（不在 `rucloud.toml`） | `scripts/upload-site.sh <資料夾> [名稱]`（新增或更新，不停機，不必重開） |
| **app-builder 產生的專案** | `~/state/dynamic.json`，名稱 `gen-<編號>` | 由 app-builder 自己部署；不要手動改 |

## 設定檔的應用（`rucloud.toml`）

程式碼都在 [rucloud repo](https://github.com/ccc-claude-opus/rucloud)。

| 名稱 | 網址 | 程式碼 | 綁定 | 密鑰檔（主機 `~/secrets/`） |
|---|---|---|---|---|
| portal | https://rucloud.cc/ 、https://portal.rucloud.cc/ | `examples/portal` | 只有靜態檔案 | — |
| showcase | https://showcase.rucloud.cc/ | `examples/showcase` | D1、KV、R2、Queues、Cron、DO、Vectorize、限流、service | — |
| hello | https://hello.rucloud.cc/ | `examples/hello` | （給 showcase 的 service binding 呼叫） | — |
| chat | https://chat.rucloud.cc/ | `examples/chat` | Durable Object + WebSocket | — |
| myshop | https://myshop.rucloud.cc/ | `apps/myshop` | D1 | `myshop.env`（`AUTH_SECRET`） |
| friendbook | https://friendbook.rucloud.cc/ | `apps/friendbook` | D1、KV | `friendbook.env`（`AUTH_SECRET`） |
| markpedia | https://markpedia.rucloud.cc/ | `apps/markpedia` | D1 | — |
| map | https://map.rucloud.cc/ | `apps/map` | D1 | — |
| music | https://music.rucloud.cc/ | `apps/music` | D1 | — |
| app-builder | https://app-builder.rucloud.cc/ | `apps/app-builder` | D1、`[dynamic]`（產生的專案成為 `gen-*` 應用） | `app-builder.env`（`AUTH_SECRET`、`APPS_URL`、選填的 AI 金鑰） |
| boardgame | https://boardgame.rucloud.cc/ | `apps/boardgame` | Durable Object + WebSocket（React 前端已建置好放在 `public/`） | — |

各應用另外有直接的 HTTP 埠號 8710～8718（沒有加密，歷史遺留；可以考慮從 `rucloud.toml` 拿掉 `port`）。

## 上傳的網站（`scripts/upload-site.sh`）

| 名稱 | 網址 | 程式碼 | 怎麼更新 | 密鑰 |
|---|---|---|---|---|
| rupm | https://rupm.rucloud.cc/ | [ccc-claude-opus/rupm](https://github.com/ccc-claude-opus/rupm) 的 `site/`（多語言套件搜尋，Worker + D1） | 在 rupm repo 執行 `./deploy.sh`（`--index` 先重新產生索引）。它會呼叫 rucloud repo 的 `deploy/upload-site.sh`，金鑰用 `RUCLOUD_SSH_KEY=<這個 repo>/secret/service_ed25519` 指定 | 有（`~/state/rupm/secrets.json`，用 `scripts/put-secrets.sh rupm …` 設定，例如 GitHub token） |
| ccc | https://ccc.rucloud.cc/ | rucloud repo 的 `sites/ccc`（陳鍾誠的個人介紹頁，只有靜態檔案） | `scripts/upload-site.sh <rucloud repo>/sites/ccc` | — |
| webportal | https://webportal.rucloud.cc/ | rucloud repo 的 `sites/webportal`（入口網站，只有靜態檔案） | `scripts/upload-site.sh <rucloud repo>/sites/webportal` | — |
| search | https://search.rucloud.cc/ | [ccc-claude-opus/rusearch](https://github.com/ccc-claude-opus/rusearch) 的 `apps/search`（Worker + rusearch-wasm，索引包內建在 `src/index.bin`；2026-12-18 上線，索引為 1,000 個 Lean 4 GitHub repo） | 先用 rusearch CLI 建新索引包換掉 `apps/search/src/index.bin`，再 `scripts/upload-site.sh <rusearch repo>/apps/search search`；步驟見 rusearch 的 `doc/deploy.md` | — |
| mybook | https://mybook.rucloud.cc/ | muse/mybook（社交筆記與書籤：書籤/網頁區塊/截圖、公開/私人、Google/GitHub OAuth 登入、Chrome extension 以 OAuth PKCE 擷取、PWA；同一專案可部署 Cloudflare/rucloud） | `scripts/upload-site.sh <mybook 資料夾> mybook`；D1 migrations 部署時自動套用 | 有（`~/state/mybook/secrets.json`：`AUTH_SECRET`、`PUBLIC_ORIGIN`，用 `scripts/put-secrets.sh mybook …` 設定；Google/GitHub client secret 之後同法加入） |

上傳的網站保留最近 10 個版本，可以回到上一版：在主機上 `rucloud rollback <名稱>`（要管理 API 的 token，見 runbook）。

## 不在主機上的網域

DNS 上可以替個別子網域加專屬記錄，蓋過 `*.rucloud.cc`，流量就不經過這台主機（例如 GitHub Pages：`CNAME <名稱> → <帳號>.github.io`，並在 GitHub 的 Pages 設定自訂網域）。rucloud 只替「屬於某個應用」的網域申請憑證，所以不會衝突。

* `rueda.rucloud.cc`：打算指到 GitHub Pages（[ccc-eda/rueda](https://github.com/ccc-eda/rueda)），**目前還沒設定**（還是解析到主機，主機上沒有這個應用所以是 404）。**不要**在主機上新增 `rueda` 應用。

## 資料在哪裡

都在主機的 `~/state/`（容器裡的 `/data`）：

* `~/state/<應用>/`：該應用的 D1（`d1/*.sqlite`）、KV、R2、Durable Objects、log、用 `put-secrets.sh` 設的密鑰（`secrets.json`）；上傳的網站還有 `versions/`（各版本的程式碼）。
* `~/state/acme/`：HTTPS 憑證與 Let's Encrypt 帳號。
* `~/state/admin-token`：管理 API 的 token。
* `~/state/managed.json`、`~/state/dynamic.json`：上傳的網站、app-builder 產生的專案清單。

刪除應用的資料要用 `rucloud delete <名稱> --purge`（只限上傳的網站），不要直接刪資料夾。
