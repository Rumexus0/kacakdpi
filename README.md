<p align="center">
  <img src="assets/banner.jpg" alt="KacakDPI Banner" width="100%" />
</p>

# KacakDPI (v2.0)

[![Son Sürümü İndir (ZIP)](https://img.shields.io/badge/İndir-KacakDPI%20v2.0%20(.zip)-10b981?style=for-the-badge)](https://github.com/Rumexus0/kacakdpi/releases/latest)

Klasik siyah CMD penceresi yerine **modern koyu temalı yönetim paneli**, **sistem tepsisi (Tray)**, **etki edilen web siteleri canlı testi**, **gizli arka plan motoru**, **çoklu uygulama takibi (Roblox, Discord, Steam)** ve **soru-cevap kurulum sihirbazı** içeren DPI bypass aracı.

Tüm betikler (`kacakdpi_core.ps1`, `KacakDPI_GUI.ps1`, `kurulum_sihirbazi.ps1`, `kaldir.ps1`) doğrudan **KacakDPI**'a aittir; harici `.cmd` profil veya servis dosyaları içermez.

> **Not:** KacakDPI bir VPN değildir. İnternet trafiğinizi üçüncü taraf sunuculara yönlendirmez; yalnızca paketlerin DPI (Derin Paket İnceleme) engellerine takılmasını önler.

## Hızlı Başlangıç

1. [Releases sayfasından](https://github.com/Rumexus0/kacakdpi/releases/latest) **`KacakDPI-v2.0.zip`** dosyasını indirin ve bir klasöre çıkarın.
2. İlk kurulum için **`kurulum.bat`** dosyasını açın (tüm siteleri test edip en uygun profili otomatik seçer).
3. Sonrasında **`KacakDPI.bat`** veya masaüstündeki **KacakDPI** kısayolundan **BAŞLAT** demeniz yeterli (siyah CMD penceresi açılmaz).
4. **Temiz Kaldırma:** **`Kaldir.bat`** (Windows servisleri, kısayol ve isteğe bağlı ayar/logları kaldırır).

> **Tarayıcıda siteler yavaş açılıyorsa (QUIC / HTTP3):**
> Chrome/Edge adres çubuğuna `chrome://flags/#enable-quic` (Edge: `edge://flags/#enable-quic`) yazıp **Experimental QUIC protocol** ayarını **Disabled** yapın ve tarayıcıyı yeniden başlatın.

## Dosya Yapısı

| Dosya | Görevi |
| --- | --- |
| `KacakDPI.bat` / `KacakDPI.vbs` | Gizli başlatıcı |
| `KacakDPI_GUI.ps1` | Modern yönetim paneli, sistem tepsisi ve canlı web sitesi testi |
| `kacakdpi_core.ps1` | Ortak motor (DNS profilleri, Mod A–D, Akıllı Seçici, Tanı Raporu, servis, log, ikon) |
| `kurulum.bat` / `kurulum_sihirbazi.ps1` | Soru-cevap kurulum sihirbazı |
| `Kaldir.bat` / `kaldir.ps1` | Otomatik kaldırıcı (Uninstaller) |
| `assets/kacakdpi.ico` | Özel KacakDPI ikonu |
| `x86/` & `x86_64/` | Derlenmiş GoodbyeDPI ve WinDivert çalışma zamanı ikilileri |

## SHA256 Doğrulama (Çalışma Zamanı İkilileri)

| Dosya | SHA256 |
| --- | --- |
| `x86/goodbyedpi.exe` | `66E202C9FCE9E769E2BC791B7FD6F56F21EAB59F607F4ED0724E0C68C430DD1F` |
| `x86/WinDivert.dll` | `625FFDD95BFABFF32D0E8A95BEABCD303C01C8BBA73B90402D4E84D6E15DD8E5` |
| `x86/WinDivert32.sys` | `29CA5CEB59C9C6993A349E82B1FD46078E6F8A302764153AB84FA22E382FCDCA` |
| `x86/WinDivert64.sys` | `E69B5BA3F0CD6CFB2983E442636E7F0B342B61B15264B0328317D4559C82CF50` |
| `x86_64/goodbyedpi.exe` | `8D412B094BB9C137FF25BA9A794D1122ECC84BB776DEBFF6C249723A13CC31CD` |
| `x86_64/WinDivert.dll` | `6110BFA44667405179C3E15E12AF1B62037E447ED59B054B19042032995E6C7E` |
| `x86_64/WinDivert64.sys` | `E69B5BA3F0CD6CFB2983E442636E7F0B342B61B15264B0328317D4559C82CF50` |

## Kaynakça ve Lisans

Çalışma zamanında kullanılan derlenmiş ikililer kendi açık kaynak lisanslarına tabidir:
- [ValdikSS/GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI)
- [cagritaskn/GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey)

KacakDPI betikleri MIT lisansı altındadır. Kullanımından doğabilecek sorumluluk kullanıcıya aittir.
