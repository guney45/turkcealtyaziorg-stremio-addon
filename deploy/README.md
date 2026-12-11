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
- **Evden erişim:** Makine şirket ağında, TV evde. Aradaki bağlantıyı Tailscale Funnel kurar:
  makineye sabit, herkese açık bir `https://<makine>.<tailnet>.ts.net` adresi verir. Makine
  Tailscale'e dışarı doğru bağlandığı için modemde/şirket ağında port açmak gerekmez ve yerel IP
  değişse de adres aynı kalır. Ücretsizdir; TV'ye Tailscale kurmak gerekmez.

## Kurulum (tek komut)

Sudo yetkisi olan normal kullanıcıyla (root değil):

```bash
curl -fsSL https://raw.githubusercontent.com/guney45/turkcealtyaziorg-stremio-addon/ubuntu-version/deploy/setup-ubuntu.sh | bash
```

Script tekrar çalıştırılabilir; her şey zaten kuruluysa sadece günceller ve kontrol eder.
Kurulum sırasında iki kez tarayıcıda onay gerekir: Tailscale hesabına giriş ve Funnel'ı açma.
Sonunda Stremio'ya girilecek `https://<makine>.<tailnet>.ts.net/manifest.json` linkini yazar.

## Claude için talimat (bu makinede kurulum isteyen kullanıcı için)

Kullanıcı "addon'u kur / 0'dan hazırla" derse:

1. Yukarıdaki tek komutu çalıştır (sudo şifresini kullanıcı girer). Repo zaten
   `/opt/turkcealtyazi`'de ise `bash /opt/turkcealtyazi/deploy/setup-ubuntu.sh` de olur.
2. Script iki yerde tarayıcıdan onay ister; çıkan linkleri kullanıcıya göster ve açmasını iste:
   - `tailscale up`: Tailscale hesabına giriş (hesabı yoksa ücretsiz açar, Google/GitHub ile olur).
   - `tailscale funnel`: tailnet'te Funnel'ı (ve HTTPS sertifikalarını) açma onayı.
3. Script'in sonunda "Addon internetten erişilebilir" ve `https://...ts.net/manifest.json`
   linkini gördüğünü doğrula. Yerel hata varsa: `cd /opt/turkcealtyazi && docker compose logs --tail=100`.
   Dış adres ilk seferde birkaç dakika gecikebilir (sertifika); `curl -I <link>` ile tekrar dene.
   Şirket ağı Tailscale'i engelliyorsa `sudo tailscale status` / `tailscale netcheck` çıktısına bak.
4. Otomatik güncellemenin çalıştığını doğrula:
   `FORCE=1 /opt/turkcealtyazi/deploy/autodeploy.sh` hatasız bitmeli; bir dakika sonra
   `cat /var/log/turkcealtyazi-autodeploy.log` hata içermemeli (değişiklik yoksa boş kalır, bu normal).
5. Makine 7/24 açık kalacaksa uyku/askıya almayı kapat:
   `sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target`
   (Masaüstü Ubuntu'da ayrıca Ayarlar → Güç → otomatik askıya alma: Kapalı.)
6. Kullanıcıya `https://...ts.net/manifest.json` linkini ver (`stremio://` değil). Evdeki TV'de
   Stremio → Eklentiler → arama kutusuna bu linki yapıştırarak kurulur.

## Faydalı komutlar

| Ne | Komut |
| --- | --- |
| Durum | `cd /opt/turkcealtyazi && docker compose ps` |
| Addon logları | `cd /opt/turkcealtyazi && docker compose logs -f addon` |
| Güncelleme logu | `tail -f /var/log/turkcealtyazi-autodeploy.log` |
| Elle güncelle | `/opt/turkcealtyazi/deploy/autodeploy.sh` |
| Zorla yeniden derle | `FORCE=1 /opt/turkcealtyazi/deploy/autodeploy.sh` |
| Durdur | `cd /opt/turkcealtyazi && docker compose down` |
| Dış adresi göster | `sudo tailscale funnel status` |
| Dış erişimi kapat | `sudo tailscale funnel --https=443 off` |
| Otomatik güncellemeyi kapat | `sudo rm /etc/cron.d/turkcealtyazi-autodeploy` |

## Notlar

- Port ve diğer ayarlar repodaki `.env` dosyasından gelir (`PORT` varsayılan 7000).
  Sunucuda `.env`'yi elle değiştirme: bir sonraki güncellemede `git reset --hard` geri alır.
  Değiştirmek istiyorsan Mac'te değiştirip push et.
- `HOST_URL` (indirme linklerinin adresi) sunucudaki `docker-compose.override.yml`'de durur.
  Bu dosya git'te değildir, güncellemeler onu silmez; setup script'i yazar.
- Funnel adresi herkese açıktır: linki bilen herkes addon'u kullanabilir (sadece altyazı
  sunar, makinedeki başka hiçbir şeye erişim vermez).
- Bu makine şirket bilgisayarı: dışarıya tünel açmak şirket kurallarına aykırı olabilir.
- Tünelsiz, sadece aynı ağ için kurmak: `TUNNEL=0 bash deploy/setup-ubuntu.sh`.
- Başka bir dalı izlemek için: `BRANCH=dal-adi bash deploy/setup-ubuntu.sh`.
