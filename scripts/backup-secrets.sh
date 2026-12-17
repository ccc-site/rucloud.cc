#!/usr/bin/env bash
# 把主機上的密鑰備份到這台電腦的 secret/server-backup/（不進版控）：
#   ~/secrets/*.env                各應用的密鑰檔
#   ~/state/<應用>/secrets.json    用 put-secrets.sh 設的密鑰
#   ~/state/admin-token            管理 API 的 token
# 主機壞掉要重建時用得到。
set -euo pipefail
source "$(dirname "$0")/env.sh"
OUT="$ROOT/secret/server-backup"
mkdir -p "$OUT"
chmod 700 "$ROOT/secret" "$OUT"
on_server 'cd ~ && tar -czf - secrets/*.env state/admin-token $(ls state/*/secrets.json 2>/dev/null)' > "$OUT/secrets.tgz"
chmod 600 "$OUT/secrets.tgz"
say "已備份到 $OUT/secrets.tgz（$(tar -tzf "$OUT/secrets.tgz" | wc -l | tr -d ' ') 個檔案）"
