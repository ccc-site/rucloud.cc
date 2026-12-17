#!/usr/bin/env bash
# 部署一個網站成 https://<名稱>.rucloud.cc/（新增或更新，不停機）：轉呼叫 rucloud repo 的 deploy/upload-site.sh，
# 用這個 repo 的 SSH 金鑰。用法同它：
#   scripts/upload-site.sh <資料夾> [名稱]
set -euo pipefail
source "$(dirname "$0")/env.sh"
[ -x "$RUCLOUD_DIR/deploy/upload-site.sh" ] || die "找不到 $RUCLOUD_DIR/deploy/upload-site.sh（用 RUCLOUD_DIR 指定 rucloud repo）"
RUCLOUD_HOST="$HOST" RUCLOUD_SSH_KEY="$KEY" RUCLOUD_DOMAIN="$DOMAIN" exec "$RUCLOUD_DIR/deploy/upload-site.sh" "$@"
