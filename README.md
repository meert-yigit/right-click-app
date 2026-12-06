# Yeni Dosya / New File

macOS Masaüstü ve Finder'da sağ tık menüsüne **"Yeni Dosya Oluştur"** ve **"Yeni Dosya ▸"** alt menüsü ekleyen hafif, yerelleştirilmiş (TR + EN) açık kaynaklı macOS uygulaması.

A lightweight, native macOS utility (TR + EN) that adds **"Create New File"** and a Windows-style **"New File ▸"** submenu to the Desktop and Finder right-click menu.

## Özellikler / Features

- **Tek Tıkla Yeni Dosya / Instant Custom File**: Sağ tıkta **"Yeni Dosya Oluştur"** (*Create New File*) seçeneğiyle hemen dosya adını yazıp oluşturun.
- **Şablon Alt Menüsü / Template Submenu**: `.txt`, `.md`, `.json`, `.csv`, `.html`, `.py`, `.js`, `.sh` şablonları + **Özel İsimle... / Custom Name...**
- **Güvenli Dosya Oluşturma / Collision-Safe Creation**: Var olan dosyaların üzerine yazmaz (`Adsız.txt`, `Adsız 2.txt` / `Untitled.txt`, `Untitled 2.txt`).
- **Anında Seçim / Instant Rename Ready**: Oluşturulan dosya Finder'da otomatik olarak seçilir; `Enter` tuşuna basıp hemen adını değiştirebilirsiniz.
- **Menü Çubuğu Kontrolü / Menu Bar Agent**: Dock ikonu olmadan menü çubuğunda sessizce çalışır; oturum açıldığında başlatma ve oluşturma sonrası davranış seçenekleri sunar.

## DMG ile Kurulum / Install via DMG

1. **[NewFile.dmg](NewFile.dmg)** dosyasını indirin (veya GitHub Releases sayfasından edinin), açın ve **`NewFile.app`** uygulamasını **Applications** klasörüne sürükleyin.
2. İlk açılışta macOS doğrulama uyarısı çıkarsa *(uygulama ad-hoc imzalı açık kaynak derlemedir)*:
   - **Sistem Ayarları ▸ Gizlilik ve Güvenlik ▸ Yine de Aç** (*System Settings ▸ Privacy & Security ▸ Open Anyway*) seçeneğine tıklayın **veya** Terminal'de şu komutu çalıştırın:
     ```bash
     xattr -cr /Applications/NewFile.app
     ```
3. **NewFile** uygulamasını başlatın ve Finder genişletmesinin **Sistem Ayarları ▸ Genel ▸ Giriş Öğeleri ve Genişletmeler ▸ Finder** (*System Settings ▸ General ▸ Login Items & Extensions ▸ Finder*) bölümünden etkin olduğunu onaylayın.
4. Menü görünmezse `Option (⌥)` tuşuna basılı tutup Dock'taki Finder simgesine sağ tıklayarak **Yeniden Başlat (Relaunch)** seçin.

## Kaynak Koddan Derleme / Build from Source

Gereksinimler / Requirements: Xcode + [`xcodegen`](https://github.com/yonaskolb/XcodeGen)

```bash
make test     # Birim testleri / Run unit tests
make install  # Derle, /Applications'a kur ve kaydet / Build, install & register
make dmg      # Dağıtılabilir NewFile.dmg oluştur / Package NewFile.dmg
```

Farklı bir geliştirici takımı ile imzalamak için / To sign with a custom team ID:

```bash
make dmg TEAM_ID=YOUR_TEAM_ID CODE_SIGN_IDENTITY="Developer ID Application"
```

> **Not / Note (iCloud Masaüstü ve Belgeler):** macOS'ta iCloud Drive "Masaüstü ve Belgeler Klasörleri" senkronizasyonu açıksa, Apple'ın kendi iCloud sağlayıcısı üçüncü taraf Finder Sync sağ tık menülerini Masaüstü üzerinde bastırabilir. Bu durumda Finder araç çubuğu düğmesini veya menü çubuğundaki **"Masaüstünde Yeni Dosya..."** kısayolunu kullanabilirsiniz.
