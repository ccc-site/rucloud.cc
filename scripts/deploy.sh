#!/usr/bin/env bash
# 更新主機：拉下這個 repo 與 rucloud repo 的最新版，重建映像（版本有變時）並套用。
# 改了 rucloud.toml、docker-compose.yml、Dockerfile，或 rucloud repo 的 examples/、apps/ 之後執行。
# 只影響 rucloud.toml 裡的應用；用 upload-site.sh 部署的網站（ccc、webportal、rupm）不受影響。
#
#   scripts/deploy.sh
set -euo pipefail
source "$(dirname "$0")/env.sh"
say "主機：拉下最新的設定與程式碼"
on_server 'set -e; cd ~/rucloud.cc && git pull --ff-only -q && git log --oneline -1; cd ~/rucloud && git pull --ff-only -q && git log --oneline -1'
say "主機：檢查設定"
on_server 'cd ~/rucloud.cc && docker compose build -q && docker compose run -T --rm --no-deps --entrypoint rucloud rucloud check /etc/rucloud/rucloud.toml | tail -1'
say "主機：套用（rucloud 重開，網站中斷十幾秒）"
on_server 'set -e; cd ~/rucloud.cc && docker compose up -d --force-recreate 2>&1 | tail -1
for i in $(seq 1 60); do curl -fs -o /dev/null http://127.0.0.1:8799/health && break; sleep 1; done
curl -fsS -o /dev/null http://127.0.0.1:8799/health && echo "健康檢查通過"'
"$(dirname "$0")/status.sh"
