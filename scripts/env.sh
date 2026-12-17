# 共用設定：其他腳本用 source 載入。都可以用環境變數蓋掉。
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST="${RUCLOUD_HOST:-service@139.162.90.34}"
DOMAIN="${RUCLOUD_DOMAIN:-rucloud.cc}"
# SSH 金鑰：預設用 secret/ 裡的（不進版控）；舊的位置 ~/.ssh/claude_rucloud_service 也可以
KEY="${RUCLOUD_SSH_KEY:-$ROOT/secret/service_ed25519}"
[ -f "$KEY" ] || KEY="$HOME/.ssh/claude_rucloud_service"
# rucloud repo（裡面有 deploy/upload-site.sh、deploy/put-secrets.sh）
RUCLOUD_DIR="${RUCLOUD_DIR:-$ROOT/../../rust/rucloud}"

die() { printf '錯誤：%s\n' "$*" >&2; exit 1; }
say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
[ -f "$KEY" ] || die "找不到 SSH 金鑰：放在 $ROOT/secret/service_ed25519（見 AGENTS.md），或用 RUCLOUD_SSH_KEY 指定"
SSH=(ssh -i "$KEY" -o BatchMode=yes -o ConnectTimeout=15 -o StrictHostKeyChecking=accept-new)
on_server() { "${SSH[@]}" "$HOST" "$@"; }
