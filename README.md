# Cmder Türkçe Dil Paketi

Cmder'in arayüzünü (ConEmu menüleri, sağ tık menüsü, Ayarlar penceresi ve ipuçları)
Türkçe yapan dil paketi.

ConEmu'da hazır Türkçe çeviri **yoktur**; bu depo ConEmu'nun dil dosyasına
`tr: Türkçe` dilini ekler. Çevrilen metin sayısı: **1278 / 1278** (eksik yok).

- Menüler ve sağ tık ipuçları: 17
- İletişim kutusu metinleri: 202
- Ayar etiketleri ve düğmeler: 623
- Ayar açıklama balonları: 436

## Kurulum

1. Tüm cmder/ConEmu pencerelerini kapatın (betik açıkken kurulumu reddeder).
2. Depoyu indirin: **Code → Download ZIP** ya da `git clone`.
3. `install-tr.ps1` dosyasına sağ tık → **PowerShell'de çalıştır**.
   Yönetici izni (UAC) ister, çünkü cmder genelde `C:\Program Files (x86)` altındadır.

Komut satırından:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-tr.ps1
```

Cmder başka bir klasördeyse:

```powershell
powershell -ExecutionPolicy Bypass -File .\install-tr.ps1 -CmderRoot "D:\tools\cmder"
```

Sonra cmder'i açın. **Ayarlar → Genel → Arayüz dili** listesinde `tr: Türkçe`
görünür ve seçili gelir.

## Ne değişiyor?

| Dosya | Değişiklik |
| --- | --- |
| `vendor\conemu-maximus5\ConEmu\ConEmu.l10n` | Türkçe metinler eklenir |
| `vendor\conemu-maximus5\ConEmu.xml` | Arayüz dili `tr` yapılır |
| `config\user-ConEmu.xml` | Arayüz dili `tr` yapılır |
| `config\profile.d\turkce.cmd` | UTF-8 kod sayfası + `tr_TR` yerel ayarı |
| `config\cmder-tr\backup\` | Özgün dosyaların yedeği |

Kurulum ayrıca `ConEmu.xml` ve `config` klasörüne kullanıcı yazma izni verir.
Bu olmadan Ayarlar penceresindeki **Ayarları kaydet** sessizce başarısız olur ve
dil seçimi yeniden açılışta İngilizce'ye döner.

## Güncellemeler

**`clink update` güvenlidir.** Clink yalnızca kendi exe/dll dosyalarını yeniler;
ConEmu dosyalarına ve Türkçe çeviriye dokunmaz.

**Cmder'in kendisini güncellemek çeviriyi siler.** Yeni sürüm zip'ini üzerine
açtığınızda `ConEmu.l10n` ve `ConEmu.xml` orijinaliyle değişir; Türkçe kaybolur ve
dosya yeniden salt okunur olur. Güncellemeden sonra tek komut yeterli:

```powershell
powershell -ExecutionPolicy Bypass -File .\reapply.ps1
```

`reapply.ps1` çeviriyi geri koyar, dili `tr` yapar, yazma iznini yeniden verir ve
doğrular. Kurulum bu betiğin bir kopyasını `config\cmder-tr\` içine de bırakır,
yani depo klasörünü silseniz bile elinizde kalır.

## Sorun giderme

| Belirti | Neden | Çözüm |
| --- | --- | --- |
| Dil listesinde yalnızca `en: English` var | Dil dosyası geçersiz, ConEmu yüklemeyi reddediyor | `reapply.ps1` çalıştırın; `tools\build_l10n.py` doğrulamayı gösterir |
| `tr: Türkçe` seçiliyorum, İngilizce kalıyor | `ConEmu.xml` salt okunur, ayar kaydedilmiyor | `fix-permissions.ps1` çalıştırın |
| Türkçe harfler kutu/`?` görünüyor | Yazı tipi veya kod sayfası | Ayarlar → Yazı tipleri'nde `Consolas`/`Cascadia Mono` seçin; `config\profile.d\turkce.cmd` dosyası duruyor mu bakın |
| Kurulum "Cmder/ConEmu çalışıyor" diyor | Açık pencere var | Tüm cmder pencerelerini kapatın |

## Kaldırma

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall-tr.ps1
```

Yedekleri geri yükler, UTF-8 profilini siler, dili `en` yapar.

## Çeviriye katkı

Çeviriler tek dosyada: [`translations/tr.json`](translations/tr.json)

```json
{
  "controls": {
    "bSaveSettings": "Ayarları kaydet"
  },
  "cmnhints": {
    "cbQuakeStyle": [
      "Konsol penceresini oyun konsolları gibi ekranın üstünden kaydır\r\n",
      "Tu&şlar ve Makro sayfasında ..."
    ]
  }
}
```

Kurallar:

- Aynı anahtarlar korunur; değer metin ya da metin dizisi olabilir.
- `%s`, `%u`, `%d`, `\r\n`, `\n` gibi yer tutucular aynen kalır.
- `&` işareti kısayol harfini belirtir, uygun bir harften önce korunur.
- Ürün adları çevrilmez: ConEmu, Far, Windows, cmd, PowerShell, Git.

Değişiklikten sonra dil dosyasını yeniden üretin:

```powershell
python tools\build_l10n.py
```

Betik güncel ConEmu dosyasını indirir, çevirileri ekler ve **ConEmu'nun beklediği
biçimi doğrular**. Çevrilmemiş yeni anahtar olursa İngilizce gösterilir ve sayısı
raporlanır, dosya yine geçerli kalır.

## Teknik not: ConEmu dil dosyası biçimi

ConEmu (`CLngRc::LoadSection`) her kaydı **tersten** okur ve şu sırayı şart koşar:

```
{ "en": "...", "ru": "...", ..., "tr": "...", "id": 1234 }
```

- `en` **ilk** alan olmalı.
- `id` **son** alan olmalı.
- Dil alanı `id`'den önce gelmeli.

Bu sıra bozulursa ConEmu dosyayı yüklemeyi tamamen bırakır; dil listesinde yalnızca
`en: English` kalır ve hata göstermez. Bu depodaki `tools\build_l10n.py` biçimi
her zaman doğru üretir.

## Lisans

[MIT](LICENSE) — çeviri metinleri ve betikler serbestçe kullanılabilir.
ConEmu ve Cmder kendi lisanslarına tabidir.
