#!/usr/bin/env bash
# 看 log。
#   scripts/logs.sh            rucloud 本身最近的 log（docker compose logs）
#   scripts/logs.sh -f         持續看
#   scripts/logs.sh <應用>      某個應用最近的 log（例如 rupm、myshop）
set -euo pipefail
source "$(dirname "$0")/env.sh"
case "${1:-}" in
  "") on_server 'cd ~/rucloud.cc && docker compose logs --tail 100' ;;
  -f) exec "${SSH[@]}" -t "$HOST" 'cd ~/rucloud.cc && docker compose logs -f --tail 50' ;;
  *) on_server "curl -fsS -H \"Authorization: Bearer \$(cat ~/state/admin-token)\" 'http://127.0.0.1:8799/apps/$1/logs?n=100'" \
       | python3 -c 'import json,sys; [print(e["ts"], e["kind"], e["message"]) for e in json.load(sys.stdin)]' ;;
esac
