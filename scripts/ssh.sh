#!/usr/bin/env bash
# 以 service 帳號登入主機；給了指令就只執行那個指令。
#   scripts/ssh.sh
#   scripts/ssh.sh 'docker compose -f ~/rucloud.cc/docker-compose.yml ps'
set -euo pipefail
source "$(dirname "$0")/env.sh"
if [ $# -eq 0 ]; then exec ssh -i "$KEY" "$HOST"; else on_server "$@"; fi
