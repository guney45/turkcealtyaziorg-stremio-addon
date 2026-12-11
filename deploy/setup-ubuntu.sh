#!/usr/bin/env bash
# Ubuntu'da addon'u sıfırdan 7/24 çalışır hale getirir. Tekrar çalıştırmak güvenlidir.
#
#   1. git, curl, cron ve Docker'ı kurar (yoksa)
#   2. Repoyu /opt/turkcealtyazi'ye klonlar (varsa günceller)
#   3. addon + FlareSolverr'ı docker compose ile başlatır
#   4. Her dakika GitHub'ı kontrol eden otomatik güncellemeyi (cron) kurar
#
# Kullanım (sudo yetkili normal kullanıcıyla, root olarak DEĞİL):
#   curl -fsSL https://raw.githubusercontent.com/guney45/turkcealtyaziorg-stremio-addon/ubuntu-version/deploy/setup-ubuntu.sh | bash
# veya repo içinden:
#   bash deploy/setup-ubuntu.sh
#
# Ayarlanabilir: REPO_URL, BRANCH (varsayılan ubuntu-version), APP_DIR (varsayılan /opt/turkcealtyazi)

main() {
  set -euo pipefail

  local repo_url="${REPO_URL:-https://github.com/guney45/turkcealtyaziorg-stremio-addon.git}"
  local branch="${BRANCH:-ubuntu-version}"
  local app_dir="${APP_DIR:-/opt/turkcealtyazi}"
  local log_file="/var/log/turkcealtyazi-autodeploy.log"
  local user
  user="$(id -un)"

  if [ "$(id -u)" -eq 0 ]; then
    echo "Bunu root olarak değil, sudo yetkisi olan normal kullanıcınla çalıştır." >&2
    exit 1
  fi

  step() { printf '\n==> %s\n' "$*"; }

  step "Paketler (git, curl, cron)"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git curl ca-certificates cron
  sudo systemctl enable --now cron

  step "Docker"
  if ! command -v docker >/dev/null 2>&1; then
    curl -fsSL https://get.docker.com | sudo sh
  else
    echo "Docker zaten kurulu: $(docker --version)"
  fi
  sudo systemctl enable --now docker
  if ! id -nG "$user" | grep -qw docker; then
    sudo usermod -aG docker "$user"
    echo "$user docker grubuna eklendi (yeni oturumlarda sudo'suz docker çalışır)."
  fi
  # Bu oturumda grup üyeliği henüz geçerli olmayabilir; docker'ı gerekirse sudo ile çağır.
  local docker="docker"
  docker info >/dev/null 2>&1 || docker="sudo docker"

  step "Repo: $app_dir ($branch)"
  if [ ! -d "$app_dir/.git" ]; then
    sudo mkdir -p "$app_dir"
    sudo chown "$user:$user" "$app_dir"
    git clone -q --branch "$branch" "$repo_url" "$app_dir"
  else
    sudo chown -R "$user:$user" "$app_dir"
    git -C "$app_dir" fetch -q origin "$branch"
    git -C "$app_dir" checkout -q -B "$branch" "origin/$branch"
    git -C "$app_dir" reset -q --hard "origin/$branch"
  fi
  chmod +x "$app_dir/deploy/"*.sh
  echo "Commit: $(git -C "$app_dir" log -1 --format='%h %s')"

  step "Konteynerleri başlat (ilk derleme birkaç dakika sürebilir)"
  (cd "$app_dir" && $docker compose up -d --build --remove-orphans)

  step "Otomatik güncelleme (her dakika)"
  sudo touch "$log_file"
  sudo chown "$user:$user" "$log_file"
  sudo tee /etc/cron.d/turkcealtyazi-autodeploy >/dev/null <<EOF
# GitHub'da yeni commit varsa addon'u yeniden derleyip başlatır (deploy/setup-ubuntu.sh kurdu)
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
BRANCH=$branch
* * * * * $user flock -n /tmp/turkcealtyazi-autodeploy.lock $app_dir/deploy/autodeploy.sh >> $log_file 2>&1
EOF
  sudo chmod 644 /etc/cron.d/turkcealtyazi-autodeploy
  echo "Cron kuruldu: /etc/cron.d/turkcealtyazi-autodeploy  (log: $log_file)"

  step "Kontrol"
  local port ip ok=0
  port="$(grep -E '^PORT=' "$app_dir/.env" 2>/dev/null | cut -d= -f2 | tr -d '"' || true)"
  port="${port:-7000}"
  for _ in $(seq 1 30); do
    if curl -fsS "http://127.0.0.1:$port/manifest.json" >/dev/null 2>&1; then ok=1; break; fi
    sleep 2
  done
  ip="$(hostname -I | awk '{print $1}')"
  (cd "$app_dir" && $docker compose ps)

  if [ "$ok" = 1 ]; then
    echo
    echo "Addon çalışıyor."
    echo "Stremio'ya kurulum linki:  http://$ip:$port/manifest.json"
    echo "Bu makinenin IP'si değişirse link bozulur: modemden bu makineye sabit IP (DHCP rezervasyonu) ver."
  else
    echo "UYARI: http://127.0.0.1:$port/manifest.json 60 sn içinde cevap vermedi." >&2
    echo "Loglar: cd $app_dir && docker compose logs --tail=100" >&2
    exit 1
  fi
}

main "$@"
exit $?
