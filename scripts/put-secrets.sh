#!/usr/bin/env bash
# 設定應用的密鑰（對應 wrangler secret put）：轉呼叫 rucloud repo 的 deploy/put-secrets.sh。用法同它：
#   scripts/put-secrets.sh <應用> <secrets 檔> [名稱...]
# secrets 檔請放在 secret/ 底下（不進版控），例如 secret/rupm.env。
set -euo pipefail
source "$(dirname "$0")/env.sh"
[ -x "$RUCLOUD_DIR/deploy/put-secrets.sh" ] || die "找不到 $RUCLOUD_DIR/deploy/put-secrets.sh（用 RUCLOUD_DIR 指定 rucloud repo）"
RUCLOUD_HOST="$HOST" RUCLOUD_SSH_KEY="$KEY" exec "$RUCLOUD_DIR/deploy/put-secrets.sh" "$@"
