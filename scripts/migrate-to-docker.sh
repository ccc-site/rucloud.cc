#!/usr/bin/env bash
# 一次性：把 rucloud.cc 主機從 systemd 改成 docker compose。要 root，在自己的電腦上執行：
#
#   ssh root@139.162.90.34 'bash -s' < scripts/migrate-to-docker.sh
#
# 步驟（前面都不影響網站，最後換手時中斷約 15 秒）：
#   1. 安裝 Docker（docker.io、docker-compose-v2），把 service 加進 docker 群組
#   2. 以 service 下載這個 repo 到 ~/rucloud.cc、更新 ~/rucloud，建好映像、檢查設定
#   3. 停掉舊的 systemd 服務，啟動容器；90 秒內健康檢查沒過就自動退回 systemd
# 資料（~/state）、密鑰（~/secrets）原地沿用，不搬動。再跑一次不會壞事（已經換好就只更新）。
set -euo pipefail

SVC=service
HOME_DIR=/home/$SVC
REPO=https://github.com/ccc-site/rucloud.cc.git

say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
die() { printf '錯誤：%s\n' "$*" >&2; exit 1; }
# 新的登入 session：docker 群組立刻生效。</dev/null：這個腳本是 `bash -s` 從標準輸入讀進來的，
# 裡面的指令（例如 docker compose run）若讀標準輸入，會把腳本剩下的內容吃掉，後面的步驟就不會執行
as_svc() { su - "$SVC" -c "$1" </dev/null; }

[ "$(id -u)" -eq 0 ] || die "請用 root 執行"
id "$SVC" >/dev/null 2>&1 || die "找不到帳號 $SVC"
[ -d "$HOME_DIR/state" ] || die "找不到 $HOME_DIR/state（資料應該在那裡）"

say "1. 安裝 Docker"
export DEBIAN_FRONTEND=noninteractive
if ! command -v docker >/dev/null || ! docker compose version >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  apt-get update -qq </dev/null
  apt-get install -y -qq docker.io docker-compose-v2 docker-buildx git curl </dev/null >/dev/null
fi
systemctl enable --now docker >/dev/null
usermod -aG docker "$SVC"
docker --version; docker compose version

say "2. 準備設定與映像（網站照常運作）"
if [ -d "$HOME_DIR/rucloud.cc/.git" ]; then
  as_svc 'cd ~/rucloud.cc && git pull --ff-only -q'
else
  as_svc "git clone -q $REPO ~/rucloud.cc"
fi
as_svc 'cd ~/rucloud && git pull --ff-only -q'
grep -q "^SERVICE_UID=" "$HOME_DIR/rucloud.cc/.env" 2>/dev/null || \
  printf 'SERVICE_UID=%s\nSERVICE_GID=%s\n' "$(id -u $SVC)" "$(id -g $SVC)" > "$HOME_DIR/rucloud.cc/.env"
chown "$SVC:$SVC" "$HOME_DIR/rucloud.cc/.env"
as_svc 'cd ~/rucloud.cc && docker compose build -q'
as_svc 'cd ~/rucloud.cc && docker compose run -T --rm --no-deps --entrypoint rucloud rucloud check /etc/rucloud/rucloud.toml | tail -1'

say "3. 換手：停掉 systemd 的 rucloud，啟動容器"
if systemctl is-enabled --quiet rucloud 2>/dev/null || systemctl is-active --quiet rucloud 2>/dev/null; then
  systemctl stop rucloud
  systemctl disable rucloud >/dev/null 2>&1 || true
fi
as_svc 'cd ~/rucloud.cc && docker compose up -d' 2>&1 | tail -1
ok=0
for _ in $(seq 1 90); do
  if curl -fs -o /dev/null http://127.0.0.1:8799/health; then ok=1; break; fi
  sleep 1
done
if [ "$ok" -ne 1 ]; then
  as_svc 'cd ~/rucloud.cc && docker compose logs --tail 40' || true
  say "健康檢查沒過：退回 systemd"
  as_svc 'cd ~/rucloud.cc && docker compose down' || true
  systemctl enable --now rucloud
  die "已經退回原本的 systemd 服務，網站照常運作；看上面的 log 找原因"
fi

say "完成：rucloud 改由 docker compose 執行"
as_svc 'cd ~/rucloud.cc && docker compose ps --format "{{.Name}} {{.Image}} {{.Status}}"'
printf '  https://rucloud.cc/ → %s\n' "$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 https://rucloud.cc/ || true)"
cat <<EOF

舊的 systemd 服務已停用（/etc/systemd/system/rucloud.service 還在，需要時可以退回）：
  su - $SVC -c 'cd ~/rucloud.cc && docker compose down' && systemctl enable --now rucloud
EOF
