# Gizlilik sayfası: her sözün dayanağı

Sayfa: [privacy-policy.html](privacy-policy.html). Hazırlandığı tarih: 24 Aralık 2026.
Hem 1.7.0 (15) hem 1.7.1 (16) için geçerlidir. İki paketin SDK listesi ve
`AndroidManifest.xml` dosyası birebir aynıdır. Tek fark ebeveyn panelindeki
Animal Match kartıdır, sayfada "From version 1.7.1 on" diye yazar.

Bu metin hukuki danışmanlık yerine geçmez.

## Kod ve Google kaynakları

| Sayfadaki söz | Koddaki yeri | Google kaynağı (24 Aralık 2026'da okundu) |
|---|---|---|
| Hesap yok; ad, konum, kişiler, kamera istenmez | Birleşik manifestteki izinler; metin alanı yalnızca aramada | |
| Cihaz bilgisi, dil, sürüm, yükleme kaynağı | `firebase_core`, `firebase_analytics` | [Firebase veri bildirimi](https://firebase.google.com/docs/android/play-data-disclosure), [Analytics boyutları](https://support.google.com/analytics/answer/9268042) |
| Yükleme kimlikleri, app set ID, hesapla ilgili diğer kimlikler | `play-services-ads` 24.1.0, `firebase-installations` 20.0.0 | [AdMob veri bildirimi](https://developers.google.com/admob/android/privacy/play-data-disclosure), [app set ID](https://developer.android.com/identity/app-set-id) |
| IP adresi ve yaklaşık konum | | [Analytics veri bildirimi](https://support.google.com/analytics/answer/11582702), AdMob veri bildirimi |
| Kullanım bilgisi | `lib/services/analytics_service.dart` | [Otomatik olaylar](https://support.google.com/analytics/answer/9234069) |
| Satın alma bilgisi (ürün, fiyat) | `lib/providers/purchase_provider.dart` | Analytics veri bildirimi, "In-app purchases" |
| Çökme raporları | `lib/main.dart`, `_initFirebase` | Firebase veri bildirimi, "Crashlytics" |
| Tanılama bilgisi: çökme kayıtları, açılış süresi, donma sıklığı, enerji kullanımı | `play-services-ads` 24.1.0 | AdMob veri bildirimi, "Diagnostic information" |
| Reklam istekleri çocuklara yönelik, en çok G | `AdService.childDirectedConfiguration` | [AdMob hedefleme](https://developers.google.com/admob/android/targeting) |
| Analytics reklam kimliğini almaz, reklam kişiselleştirmez | Manifest: `google_analytics_adid_collection_enabled`, `google_analytics_default_allow_ad_personalization_signals` | [Veri toplama ayarları](https://firebase.google.com/docs/analytics/android/configure-data-collection) |
| Satın almadan sonra reklam yüklenmez | `AdService.ensureAdsEnabled` | |
| Siparişte görülenler | | [Sipariş yönetimi](https://support.google.com/googleplay/android-developer/answer/2741495) |
| Kendi sunucumuz ve başka reklam SDK'sı yok | `lib` içinde HTTP istemcisi yok; AAB'nin bağımlılık listesi | |
| Ses kaydı yalnızca cihazda, geçici | `audio_recorder_service.dart`, `voice_recorder_widget.dart` | |
| Android yedeği | Manifestte `allowBackup` yok, varsayılan açık | [Auto Backup](https://developer.android.com/identity/data/autobackup) |
| Analytics, son kullanımdan sonra en çok 14 ay | Kodda değil, Analytics ayarında | [Veri saklama](https://support.google.com/analytics/answer/7667196) |
| Crashlytics 90 gün | | [Firebase gizlilik](https://firebase.google.com/support/privacy) |

## Eski sayfada yanlış veya dayanaksız olanlar

- "The App does not show ads": uygulama AdMob reklamı gösteriyor.
- "Anonymous information": yükleme kimlikleri aynı cihazı yeniden tanıtabiliyor.
- "We never share ... with anyone else": bilgiler Google'a gidiyor.
- "Industry-standard security measures": bizim uyguladığımız ayrı bir önlem yok.
- "We need your permission": uygulama izin istemiyor, yalnızca bilgi gösteriyor.

## Koddan görülemeyen, hesap sahibinin denetleyeceği ayarlar

- Google Analytics > Yönetici > Veri saklama: 2 veya 14 ay olmalı.
- Google Analytics > Google sinyalleri: kapalı olmalı. Açıksa sayfadaki veri
  listesi ve 14 ay sözü eksik kalır.
- AdMob'da uyumlulaştırma (mediation) veya ek reklam ortağı açıksa 6. bölüm
  yeniden yazılmalı.
