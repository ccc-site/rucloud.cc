# rucloud.cc 用的映像：官方 release 的 rucloud 執行檔 + Node.js（跑 Worker）。
# 不在主機上編譯 Rust（1 GB 記憶體編不動），直接下載 GitHub Releases 的執行檔並驗證 SHA-256。
#
#   docker compose build                         # 用 docker-compose.yml 裡的 RUCLOUD_VERSION
#   RUCLOUD_VERSION=v1.8.0 docker compose build  # 換版本
FROM node:24-bookworm-slim

ARG RUCLOUD_VERSION=v1.9.1
ARG TARGETARCH

# curl 也給健康檢查用；setcap 讓 rucloud 不是 root 也能聽 80 / 443
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl libcap2-bin; \
    case "$TARGETARCH" in \
      amd64) target=x86_64-unknown-linux-musl ;; \
      arm64) target=aarch64-unknown-linux-musl ;; \
      *) echo "不支援的架構 $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    name="rucloud-${RUCLOUD_VERSION}-${target}"; \
    base="https://github.com/ccc-claude-opus/rucloud/releases/download/${RUCLOUD_VERSION}"; \
    cd /tmp; \
    curl -fsSLO "$base/$name.tar.gz"; \
    curl -fsSLO "$base/$name.tar.gz.sha256"; \
    sha256sum -c "$name.tar.gz.sha256"; \
    tar -xzf "$name.tar.gz"; \
    install -m 755 "$name/rucloud" /usr/local/bin/rucloud; \
    setcap cap_net_bind_service=+ep /usr/local/bin/rucloud; \
    rm -rf /tmp/rucloud-*; \
    apt-get purge -y libcap2-bin; \
    apt-get autoremove -y; \
    rm -rf /var/lib/apt/lists/*; \
    rucloud --version

ENTRYPOINT ["rucloud"]
CMD ["serve", "/etc/rucloud/rucloud.toml"]
