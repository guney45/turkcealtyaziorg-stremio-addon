# Ubuntu sunucuda 7/24 çalıştırma + otomatik güncelleme

Bu klasör, addon'u bir Ubuntu makinede sürekli çalıştırmak ve GitHub'a her push'ta
kendiliğinden güncellemek için gereken her şeyi içerir.

## Nasıl çalışır

- `docker compose` addon'u ve FlareSolverr'ı başlatır. `restart: unless-stopped` sayesinde
  makine yeniden açıldığında ikisi de otomatik kalkar.
- `/etc/cron.d/turkcealtyazi-autodeploy` her dakika `deploy/autodeploy.sh`'ı çalıştırır.
  Script GitHub'daki `ubuntu-version` dalına bakar. Yeni commit varsa kodu çeker, imajı yeniden
  derler ve konteyneri yeniler. Yani **Mac'ten `ubuntu-version` dalına push → en geç ~1 dk sonra sunucu güncel.**
- Dışarıya port açmak, GitHub token'ı ya da webhook gerekmez (repo public, sunucu kendisi çeker).

## Kurulum (tek komut)

Sudo yetkisi olan normal kullanıcıyla (root değil):

```bash
curl -fsSL https://raw.githubusercontent.com/guney45/turkcealtyaziorg-stremio-addon/ubuntu-version/deploy/setup-ubuntu.sh | bash
```

Script tekrar çalıştırılabilir; her şey zaten kuruluysa sadece günceller ve kontrol eder.
Sonunda Stremio'ya girilecek `http://<ip>:<port>/manifest.json` linkini yazar.

## Claude için talimat (bu makinede kurulum isteyen kullanıcı için)

Kullanıcı "addon'u kur / 0'dan hazırla" derse:

1. Yukarıdaki tek komutu çalıştır (sudo şifresini kullanıcı girer). Repo zaten
   `/opt/turkcealtyazi`'de ise `bash /opt/turkcealtyazi/deploy/setup-ubuntu.sh` de olur.
2. Script'in sonunda "Addon çalışıyor" ve kurulum linkini gördüğünü doğrula.
   Hata varsa: `cd /opt/turkcealtyazi && docker compose logs --tail=100`.
3. Otomatik güncellemenin çalıştığını doğrula:
   `FORCE=1 /opt/turkcealtyazi/deploy/autodeploy.sh` hatasız bitmeli; bir dakika sonra
   `cat /var/log/turkcealtyazi-autodeploy.log` hata içermemeli (değişiklik yoksa boş kalır, bu normal).
4. Makinenin IP'sinin sabit olmasını sağla. En kolayı kullanıcının modem arayüzünden bu
   makinenin MAC adresine DHCP rezervasyonu vermesi (`ip link` ile MAC'i göster). IP değişirse
   TV'deki addon linki bozulur.
5. Makine 7/24 açık kalacaksa uyku/askıya almayı kapat:
   `sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target`
   (Masaüstü Ubuntu'da ayrıca Ayarlar → Güç → otomatik askıya alma: Kapalı.)
6. Kullanıcıya düz `http://<ip>:<port>/manifest.json` linkini ver (`stremio://` değil).

## Faydalı komutlar

| Ne | Komut |
| --- | --- |
| Durum | `cd /opt/turkcealtyazi && docker compose ps` |
| Addon logları | `cd /opt/turkcealtyazi && docker compose logs -f addon` |
| Güncelleme logu | `tail -f /var/log/turkcealtyazi-autodeploy.log` |
| Elle güncelle | `/opt/turkcealtyazi/deploy/autodeploy.sh` |
| Zorla yeniden derle | `FORCE=1 /opt/turkcealtyazi/deploy/autodeploy.sh` |
| Durdur | `cd /opt/turkcealtyazi && docker compose down` |
| Otomatik güncellemeyi kapat | `sudo rm /etc/cron.d/turkcealtyazi-autodeploy` |

## Notlar

- Port ve diğer ayarlar repodaki `.env` dosyasından gelir (`PORT` varsayılan 7000).
  Sunucuda `.env`'yi elle değiştirme: bir sonraki güncellemede `git reset --hard` geri alır.
  Değiştirmek istiyorsan Mac'te değiştirip push et.
- Başka bir dalı izlemek için: `BRANCH=dal-adi bash deploy/setup-ubuntu.sh`.
