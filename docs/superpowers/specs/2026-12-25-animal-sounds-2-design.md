# Animal Sounds 2.0 tasarımı

Tarih: 25 Aralık 2026. Görev: ANSO-006, 1. adım. Durum: 25 Aralık'ta onaylandı; Play, mağaza metni ve yayın ayrıca sorulur. Örnek ekranlar `docs/play-store/2.0-ornek/` klasöründe, örnek proje yerel `design/2.0-ornek` dalında.

## Fikir

Çocuk evinin önünden bir patikaya çıkar ve hayvanların yaşadığı yerlere yürür. Bir yere girer, çalıların arkasına bakar, bulduğu hayvan sahnede canlanır ve albüme çıkartma olarak yapışır. Araç Sesleri'nden harita, canlı sahne, dolan koleksiyon ve büyük düğme fikri alınır; ada, asfalt, levha, garaj, oyunlar ve yazı tipi alınmaz. Bu uygulamanın dili tahta tabela, kütük dilimi, pati izi ve doğa renkleridir.

| Ekran | Ne yapar |
|---|---|
| Harita | 12 yaşam alanı, evden uzağa: ev, çiftlik, şehir, çayır, göl, orman, yağmur ormanı, savan, çöl, deniz, dağlar, buzullar. Altta Bugün, Oyunlar, Albüm |
| Yaşam alanı | Durak durak gezilir. Bulunan hayvan açıkta ve adıyla, bulunmayan çalı arkasında ve patiyle durur |
| Sahne | Pati düğmesi ses çalar. Hayvan nefes alır, zıplar, sesin gücüyle büyür; otlar yatar, toz ve yaprak uçar. Azaltılmış harekette hayvan durur, yalnızca bir ışık halkası parlar |
| Albüm | Her alana bir sayfa. Bulunan hayvan beyaz kenarlı çıkartma, bulunmayan yalnızca kenar çizgisi. Çıkartma sahneyi, çizgi hayvanın saklandığı durağı açar |

**Harita: Gezegen (karar).** Parmakla döndürülen küçük bir dünya; her seferinde tek ve büyük bir alan görünür. Öbür seçenek (aşağı kaydırılan patika) Araç Sesleri'nin haritasına daha yakındı; Play birbirine çok benzeyen uygulamaları ihlal örneği sayıyor.

**Ormanda 36, şehirde 4 hayvan.** Haritada her alan aynı büyüklüktedir. İçeride bir durakta en çok 6 hayvan vardır: orman 6 durak, savan 3, şehir 1. `AnimalHome` değerleri değişmez, çünkü haftalık görevler onları okur.

## Bugünkü özelliklerin yeri

| Bugün | 2.0'da |
|---|---|
| Hayvan listesi, gruplar, arama | Harita ve yaşam alanları; arama sol üstte, boşken 153 hayvanın listesi |
| Hayvan bilgisi, boyama, ses kaydı, favori | Sahnede kitap, palet, mikrofon, kalp. Cihazın sesli okuması aynı |
| Quiz, sesi tahmin et, karşılaştırma | Oyunlar. Kuralları ve rekorları aynı |
| Günlük keşif, seri, haftalık görev | Bugün |
| Koleksiyon, favoriler, boyama galerisi, başarılar | Albüm: alan sayfaları, Sevdiklerim, Resimlerim, Rozetler |
| Ebeveyn paneli, bildirimler, ayarlar, reklam kaldırma, paylaşma, kaynaklar | Sağ üstteki çark. Ebeveyn kapısının bugün durduğu her yerde durur |
| Puan daveti, Animal Match kartı | Bugün sayfasında, günün hayvanının altında. Gösterilme koşulları aynı; kart ancak yarısı ekranda göründüğünde gösterilmiş sayılır. Davet ebeveyn panelinde de kalır |

**Tek görünüm (karar, 25 Aralık):** sayfaların hepsi ve bütün pencereler tabela, kütük ve kâğıttan yapılır; ilk kararda bilgi, boyama, favori, oyun ve ebeveyn sayfaları eski görünümde kalıyordu. Değişen yalnızca görünümdür: oyun kuralları, kayıt anahtarları, satın alma, ebeveyn kilidi, reklamların yeri ve sıklığı aynı kalır. Ebeveyn sayfaları aynı aileden ama sakindir. Ortak parçalar `lib/nature` içindedir, `test/new_look_test.dart` her sayfanın onları kullandığını denetler.

**Kalkan tek şey (karar):** alttaki dört sekme. Yerini harita ve alt raf alır. Ödüllü düğmeler (quizde ipucu, ek can, iki kat puan; Rozetler'de ipucu) kalır.

## Kayıtlar

- Hayvanın `animal_repository.dart` içindeki sırası kayıtlı kimliktir, değişmez.
- Bütün kayıtlar aynı anahtarla okunur: favoriler, keşifler, seri, başarılar, haftalık görev, quiz ve oyun rekorları, istatistik, puan daveti, tanıtım kartı, bildirim ayarları, boyama dosyaları, `remove_ads` hakkı. Taşıma ve silme yok.
- Albüm `animal_discoveries` kaydından dolar: sesi dinlenmiş **veya** bilgisi açılmış hayvan bulunmuş sayılır. 1.7.2 kullanıcısı boş albümle karşılaşmaz. Başarılar bugünkü kuralla (ikisi birden) sayılmaya devam eder.

## Reklam

Günlük kullanıcı başına reklam geliri bugünkünden düşük olmamalı (rakamlar portföy oturumunda).

| Biçim | Nerede | Kurallar |
|---|---|---|
| Bant | Harita, yaşam alanı, albüm, Bugün, Oyunlar listesi, hayvan bilgisi, favoriler, quiz başlangıcı | Ekranda tek bant, yeri baştan ayrılmış, içeriğin üstünde yüzmez, düğmelerden belirgin uzak. Haritada üstte, gökyüzünün önünde: orada dokunulacak bir şey yok, üç büyük düğme altta |
| Tam ekran | Yaşam alanından haritaya, sahneden albüme ve arama listesine dönüş, oyun sonu ekranından çıkış | 10 hayvan sahnesi veya 2 biten oyun; iki reklam arasında en az 3 dakika. Bugünkü yeri (her 15. hayvanda, sesten hemen önce) kalkar. Açılışta, çıkarken ve oyun sürerken asla. Reklam, sayı dolmak üzereyken ve bekleme süresinin son dakikasında istenir: daha erken istenirse kısa ziyaretlerde görülmeden atılır |
| Ödüllü | Quizde üç düğme, Rozetler'de ipucu | Yalnızca isteyen basar; izlemeyen hiçbir hayvanı kaybetmez, duygusal baskı yok. Uygulama açılırken değil, quiz veya Rozetler açılınca istenir. 1.7.2'deki birim başka bir uygulamanındı, 2.0 kendi birimini kullanır |

Play kendi uygulamalarımızın tanıtımını da reklam sayıyor ve sayfa başına tek reklam yerine izin veriyor: Bugün'de Animal Match kartı görünürken bant görünmez, ödüllü düğmesi olan Rozetler'de bant yoktur. Sahnede ve süren oyunda bant yok: çocuk pati düğmesine art arda basar, yanlış tıklama AdMob hesabını riske atar. Çok alçak bir pencerede (bölünmüş ekran) bant yer kaplamaz, sayfa önce gelir. Sayılar tek dosyada durur; çocuk etiketi ve G sınırı aynı kalır. Birimler `lib/services/ad_units.dart` içindedir; telefonda denenecek paket o telefonu test cihazı olarak tanıtır, yoksa gerçek reklama dokunulabilir. `remove_ads` alan hiçbirini görmez; satın alma yolu çarkın içindedir. Kaynak: Play answer/9893335, AdMob answer/6201362 ve 6275345.

## Ölçümler

| Konu | Sonuç |
|---|---|
| 153 resim, PNG'den WebP'ye (kalite 90) | 34,1 MB'tan 7,0 MB'a; paket 110,2 MB'tan yaklaşık 88 MB'a (yeni manzaralar +5) |
| Aslan 512 pikselden büyüyünce | Küçük telefon 1,9 kat, net sayılır; uzun telefon 2,7 kat, yumuşak; tablet 3,5 kat, bulanık |

512 piksel sahneye yetmiyor. Aslan, zebra, baykuş, yunus ve fil Gemini'de yeniden çizdirilip 1024 piksele indirildi. Çizim aynı kaldı (iç kısımda ortalama fark 255'te 2-4), kenarlar temizlendi, dosya ortalama 107 KB; zebranın kuyruğu kaydı, yunusun birkaç damlasında mor kalıntı var. 153'ü için paket yaklaşık 98 MB olur; kullanıcı sonucu görmeden 153'üne geçilmez.

**Resim işi.** Savan hazır; 11 alanın arka planı ve saklanma yerleri Gemini'de üretilecek. Yaklaşık 17 resimde dal, su veya kaya çizili (baykuş, papağan, yunus, kuğu gibi). Bu yüzden sahnede üç hareket türü olur: yerde duran, konan, yüzen veya uçan.

**Akıcılık.** Örnek, yayın derlemesiyle 2 çekirdekli, 2 GB bellekli Android 16 emülatöründe harita, sahne ve yaşam alanında 60 kare/sn verdi. Ekran kartı kapatılıp çizim işlemciye bırakılınca sıradan bir resim listesi 23-26, sahne ve yaşam alanı 30-32, harita 12-18, albüm 4 kare/sn verdi. Gerçek zayıf telefonda ölçülmedi. Bu yüzden gezegenin zemini tek bir ağ olarak çizilir, albümdeki çıkartmalar bir kez çizilip resim olarak saklanır, haritanın hedefi listenin hızıdır, resimler gerektikçe yüklenir. Uygulamanın kendisinde (25 Aralık, `tool/speed.dart`) ekran kartıyla liste, harita, yaşam alanı ve sahne 60 kare/sn verdi. Kartsız ölçümde liste 40-45, harita 30-40, yaşam alanı 35-38, yaşam alanında yürürken 30-34, sahne 32-36 kare/sn çıktı. Albüm ilk örnekte 4 kare/sn iken şimdi iki ölçümde de liste kadar hızlı. Gerçek ama zayıf olmayan bir telefonda (26 Aralık) bütün ekranlar 58-60 kare/sn verdi: [ölçüm tablosu](../../release-notes/2.0.0-hazirlik.md#gerçek-telefonda-deneme-26-aralık).

## Aşamalar

İş uzun ömürlü ayrı bir dalda yürür; 1.7.x düzeltmeleri `master`'dan çıkabilir. Akıcılık 2. ve 3. aşamadan sonra uygulamanın kendisinde yeniden ölçülür.

| Aşama | Testler |
|---|---|
| 1. WebP ve ortak görünüm (tabela, kütük, pati) | 153 resim açılıyor ve kenarları aynı; bugünkü testler geçiyor; paket boyutu |
| 2. Sahne, ses sayfasının yerine | Dinleme kaydı, başarı ve görev sayımı aynı; sahnede reklam çağrısı yok; eski kayıttaki sayaç sorun çıkarmıyor; azaltılmış hareket; üç hareket türü |
| 3. Yaşam alanı ve harita | 153 hayvanın her biri tam bir durakta; durakta en çok 6; dokunulan hayvan açılıyor; sağdan sola düzen; tam ekran reklamın sayacı ve 3 dakikası; bant sonradan gelince hiçbir düğme kaymıyor |
| 4. Albüm, Bugün, Oyunlar, çark | 1.7.2'den alınmış kayıtla açılışta favori, boyama, seri, başarı, istatistik ve satın alma yerinde; bugünkü her sayfaya bir yol var |
| 5. Yayın öncesi | 1.7.2 üstüne güncelleme; 8 dil, 360x640, 640x360, tablet; zayıf telefonda akıcılık; mağaza görselleri yeniden |
| 6. Eski görünümde kalan sayfalar ve pencereler | Davranış testleri eski sayfalarda da geçiyor; tuval, soru yazısı ve bant ölçüleri aynı; yazı karşıtlığı en az 4,5:1, dokunma alanı en az 48 dp; eski renkler kaynakta kalmıyor |

## 2.1 için oyun fikirleri

**İz sürme:** pati izlerini takip et, sahibini bul. **Çalıda kim var:** ses bir çalıdan gelir, doğru çalıya dokununca hayvan çıkar. **Kim ne yer:** yiyeceği doğru hayvana sürükle (bilgisi kodda hazır). **Evine götür:** kaybolan hayvanı kendi alanına taşı. **Gece feneri:** karanlıkta sesini duyduğun hayvanı bul.
