# KacakDPI (v2.0)

Klasik siyah CMD penceresi yerine **modern koyu temalı kontrol paneli**, **sistem tepsisi (Tray)**, **gizli arka plan motoru**, **Windows bildirimleri**, **çoklu uygulama takibi (Roblox, Discord, Steam)** ve **soru-cevap kurulum sihirbazı** içeren DPI bypass aracı.

> **Not:** KacakDPI bir VPN değildir. İnternet trafiğinizi üçüncü taraf sunuculara yönlendirmez; sadece paketlerin DPI (Derin Paket İnceleme) engellerine takılmasını önler.

## Hızlı Başlangıç

- **Modern Arayüz (Önerilen):** `KacakDPI.bat` veya `KacakDPI.vbs` dosyasına çift tıklayın (siyah CMD penceresi açılmaz).
- **Soru-Cevap Kurulumu:** `kurulum.bat` veya `DNSTEST.bat` (ilk açılışta otomatik başlar).
- **Temiz Kaldırma:** `Kaldir.bat` (servisleri, kısayolları ve isteğe bağlı ayar/logları kaldırır).

## Öne Çıkan Özellikler (v2.0)

- **Gizli Arka Plan Motoru:** `goodbyedpi.exe` penceresiz (`CreateNoWindow` / `Hidden`) çalışır.
- **Sistem Tepsisi (Tray):** Kapatınca sağ alt köşede çalışmaya devam eder; sağ tık menüsüyle yönetilir.
- **Özel İkon:** `assets\kacakdpi.ico` GUI, tepsi ve masaüstü kısayolunda kullanılır.
- **İki Aşamalı Akıllı Seçici:** Önce 4 DNS profilini test eder, gerekirse otomatik ek bypass modları (`Mod A–D`) üretip en hızlısını seçer.
- **Çoklu Uygulama:** Roblox, Discord ve Steam için otomatik aç/kapa takibi.
- **Ağ Değişikliği Algılama:** Wi-Fi / ağ değiştiğinde bildirim verir.
- **Yapılandırılmış Ayar ve Log:** `config.json` ve döndürülen `logs\kacakdpi.log` (git'e dahil edilmez).
- **Ayrı Windows Servis Adı:** `GoodbyeDPI` yerine `KacakDPI` adıyla kurulum (eski servislerle çakışmayı önler).
- **Otomatik Kaldırıcı:** `Kaldir.bat` / `kaldir.ps1` ile tek tıkla tam temizlik.

## SHA256 Doğrulama (İkili Dosyalar)

| Dosya | SHA256 |
| --- | --- |
| `x86/goodbyedpi.exe` | `66E202C9FCE9E769E2BC791B7FD6F56F21EAB59F607F4ED0724E0C68C430DD1F` |
| `x86/WinDivert.dll` | `625FFDD95BFABFF32D0E8A95BEABCD303C01C8BBA73B90402D4E84D6E15DD8E5` |
| `x86/WinDivert32.sys` | `29CA5CEB59C9C6993A349E82B1FD46078E6F8A302764153AB84FA22E382FCDCA` |
| `x86/WinDivert64.sys` | `E69B5BA3F0CD6CFB2983E442636E7F0B342B61B15264B0328317D4559C82CF50` |
| `x86_64/goodbyedpi.exe` | `8D412B094BB9C137FF25BA9A794D1122ECC84BB776DEBFF6C249723A13CC31CD` |
| `x86_64/WinDivert.dll` | `6110BFA44667405179C3E15E12AF1B62037E447ED59B054B19042032995E6C7E` |
| `x86_64/WinDivert64.sys` | `E69B5BA3F0CD6CFB2983E442636E7F0B342B61B15264B0328317D4559C82CF50` |

## Kaynakça ve Teşekkürler

- Orijinal GoodbyeDPI: [ValdikSS/GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI)
- Türkiye uyarlaması: [cagritaskn/GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey)
- Roblox DNS/CDN düzeltme mimarisi: [LiXRDev/GoodbyeDPI-Turkey-Roblox-Fix](https://github.com/LiXRDev/GoodbyeDPI-Turkey-Roblox-Fix)

## Yasal Uyarı

Bu yazılım yalnızca **eğitim, araştırma ve erişim sorunlarını giderme** amacıyla açık kaynak (MIT) olarak paylaşılmıştır. Kullanımından doğabilecek her türlü yasal ve teknik sorumluluk tamamen kullanıcıya aittir. Roblox veya GoodbyeDPI geliştiricileriyle resmi bir bağlantısı yoktur.
