#!/usr/bin/env bash
# 一眼看主機的狀況：容器、健康檢查、記憶體、磁碟，以及每個網站的 HTTPS 回應。
set -euo pipefail
source "$(dirname "$0")/env.sh"
say "容器"
on_server 'cd ~/rucloud.cc && docker compose ps --format "{{.Name}}  {{.Image}}  {{.Status}}"; docker exec rucloud rucloud --version'
say "記憶體與磁碟"
on_server 'free -m | sed -n 1,2p; df -h / | tail -1'
say "網站（HTTPS，憑證有驗證）"
APPS="$(on_server 'curl -fsS -H "Authorization: Bearer $(cat ~/state/admin-token)" http://127.0.0.1:8799/apps' \
  | python3 -c 'import json,sys; print(" ".join(a["name"] for a in json.load(sys.stdin)))')"
for a in "" $APPS; do
  h="${a:+$a.}$DOMAIN"
  printf '  %-26s %s\n' "$h" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "https://$h/" || echo 連不上)"
done
