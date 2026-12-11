#!/usr/bin/env bash
# GitHub'daki dalı kontrol eder; yeni commit varsa kodu çeker ve addon'u
# yeniden derleyip başlatır. setup-ubuntu.sh bunu her dakika cron ile çalıştırır.
#
# Elle çalıştırmak için:  /opt/turkcealtyazi/deploy/autodeploy.sh
# Zorla yeniden derlemek: FORCE=1 /opt/turkcealtyazi/deploy/autodeploy.sh
#
# Not: git reset bu dosyanın kendisini de değiştirebilir. Bash betikleri satır
# satır okuduğu için tüm iş main() içinde; bash fonksiyonu baştan sona okur.

main() {
  set -euo pipefail
  local app_dir branch
  app_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  cd "$app_dir"
  branch="${BRANCH:-$(git rev-parse --abbrev-ref HEAD)}"

  git fetch -q origin "$branch"
  local local_rev remote_rev
  local_rev="$(git rev-parse HEAD)"
  remote_rev="$(git rev-parse "origin/$branch")"

  if [ "$local_rev" = "$remote_rev" ] && [ "${FORCE:-0}" != "1" ]; then
    return 0
  fi

  echo "[$(date '+%F %T')] Güncelleme: ${local_rev:0:7} -> ${remote_rev:0:7} ($branch)"
  git checkout -q -B "$branch" "origin/$branch"
  git reset -q --hard "origin/$branch"
  docker compose up -d --build --remove-orphans
  docker image prune -f >/dev/null
  echo "[$(date '+%F %T')] Tamam: $(git log -1 --format='%h %s')"
}

main "$@"
exit $?
