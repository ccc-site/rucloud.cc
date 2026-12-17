# rucloud.cc

https://rucloud.cc/ 這台主機的部署與維運設定：用 docker compose 跑 [rucloud](https://github.com/ccc-claude-opus/rucloud)（自架、和 Cloudflare Workers 相容的平台），上面有 rupm、範例應用與個人網站。

* 維護方式（人或 AI 都適用）：[AGENTS.md](AGENTS.md)
* 日常維護、升級、排除問題：[doc/runbook.md](doc/runbook.md)
* 有哪些網站、各自怎麼部署：[doc/sites.md](doc/sites.md)

```bash
scripts/status.sh                         # 看狀況
scripts/upload-site.sh <資料夾> [名稱]     # 部署網站到 https://<名稱>.rucloud.cc/
scripts/deploy.sh                         # 套用這個 repo 的設定變更
```

機密（SSH 金鑰、密鑰）放在 `secret/`，不進版控。
