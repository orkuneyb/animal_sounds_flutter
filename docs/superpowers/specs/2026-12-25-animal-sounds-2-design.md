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

## 7. aşama: 2-7 yaş için kolaylaştırma (26 Aralık 2026)

Dal: `feat/2.0-kolay`. Beğenilmezse `feat/2.0` olduğu gibi kalır.

**Neden.** Uygulama sahibi 2.0'ı telefonda denedi. Hızı beğendi, kullanımı küçük çocuk için zor buldu: ana ekranda bütün hayvanları dinleyecek yer yok, nereye basılacağı anlaşılmıyor. Boyamada hayvanın gerçek rengi fırçanın altından çıkmalı. İki karar verdi: ana ekran "önce bütün hayvanlar"; boyamada iki yöntem de olsun, yenisi önce gelsin.

**Çerçeve.** `FrontPage` dört yeri taşır: Hayvanlar, Keşfet (gezegen), Boya, Oyna. Altta dört büyük resim, altlarında kısa yazı. Yalnızca açık olan yer kurulur: gizli bir gezegen bellek ve kare harcar, gizli bir bant sayılmayan reklam ister. Hayvanlar sayfasının kaydırma yeri ve grubu hatırlanır. Telefonun geri tuşu öbür yerlerden Hayvanlar'a, oradan uygulamanın dışına götürür. Bugün ve Albüm gezegende durur.

**Hayvanlar (ana ekran).**

- Telefonda dik iki sütun, geniş ekranda daha çok. Üstte bant, altında yuvarlak hayvan resimleriyle gruplar, köşede küçük çark; arama grupların sonunda, kaydırınca görünür.
- Karta dokunmak yalnızca ses çalar: hayvan zıplar ve sesiyle büyür, sayfa değişmez. Aynı kart sesi baştan çalar, başka kart öncekini susturur. Ses kalkan parmakla başlar, yoksa kaydırma ses çalardı.
- Ses bitince ad okunur (cihazın sesi). Ayarlardan kapanır; yeni kayıt `read_animal_names`, varsayılan açık. Okuma bittiğini bildirmezse 4 saniye sonra bitmiş sayılır.
- Sahneye giden düğme son dinlenen kartın üst köşelerinden birinde belirir: parmağın bastığı yarının karşısında, adın üstüne binmeden. Üzerinde hayvanın kendi yerindeki büyük resmi vardır. Böylece aynı yere yavaş yavaş basan çocuk da sayfa açmaz. Son dokunuştan 1,5 saniye geçmeden basılırsa sayfa açmaz, sesi yeniden çalar: aynı yere art arda basan çocuk sayfa değiştirmez.
- Sıra yalnızca gösterme sırasıdır (`AnimalRepository.familiarFirst`); kayıtlı kimlik değişmez.
- Dinlemek bugünkü gibi sayılır. Süren sesin içine dokunmak aynı dinlemedir, yoksa art arda basan çocuk rozetleri şişirir.
- İlk açılışta bir el bir hayvana dokunup gösterir, ilk dokunuşta kaybolur ve bir daha gelmez (`home_hand_seen`). Ebeveyn penceresi açıkken görünmez.

**Dokunulabilir görünüm.** Çocuğun dokunacağı her şey: kalın beyaz kenar, gölge, ara sıra hafif kıpırdama; en az 64 dp, araları en az 12 dp. Dokunulmayan hiçbir şey beyaz kenar taşımaz. Azaltılmış harekette kıpırdama yok. Yapacak işi olmayan düğme (boş tuvalde geri al gibi) beyaz kenarını bırakır. Ebeveyn işleri (arama, çark, favorileri temizle) küçük ve kenarsızdır, en az 48 dp. Reklam düğmesi (ipucu, bir şans daha, puanı ikiye katla) aynı görünür ama kıpırdamaz: hiçbir şey çocuğu reklama çağırmaz. Her birinde oynat işareti ve "reklam" sözü vardır, yalnız işaretli olanı yoktur (`test/ad_label_test.dart`, sekiz dil). Rozetler sayfasında yirmi düğme yerine başta bir tane var: sıradaki gizli rozetin ipucunu verir. Kuralı `test/touch_rule_test.dart` çocuk sayfalarının hepsinde sekiz ekran boyunda, Almanca ve Arapça; soru, cevap, sonuç, kayıt gibi anlarda iki telefon boyunda denetler. Yazıyla soran pencereler (sil, temizle) kuralın dışındadır.

**Okuma bilmeyen çocuk.** Yarışma her soruyu kendiliğinden okur, ses sorusunda ardından hayvanın sesi çalar; cevap veren çocuk okumayı keser. Yeni sorunun şıkları parmak 0,8 saniye dinlenmeden dokunma almaz: "Tekrar oyna"ya veya son şıkka art arda basan çocuk yeni soruyu istemeden cevaplamaz (`test/answer_rest_test.dart`). Sesi tahmin ette de öyle. Sesi tahmin et ilk sesten önce bir kez ne sorulduğunu, Karşılaştır ne yapılacağını söyler. Yarışma başlangıcı seçilen oyunu anlatır. Sahnedeki bilgi dokununca okunur; bilgi sayfasındaki ve günün hayvanındaki fotoğraf dokununca sesi çalar. Hepsi `NameReader` ile okunur: sayfayla biter, uygulama ekranda değilken başlamaz, 3 saniyede başlamayan ses yok sayılır. Bu okumalar "Adları söyle" ayarına bağlı değildir; ayar yalnızca hayvan adları ve tur sonu içindir.

**Rozet işareti.** Yeni rozet pencere açmaz: köşede 64 dp bir madalya 2,8 saniye görünüp gider, dokunuşu almaz, art arda gelenler sıraya girer (`lib/widgets/badge_sign.dart`).

**Boyama.**

- Boya'ya basınca seçme sayfası: boyanmışlar renkli, boyanmamışlar soluk. "Boyanmış" bilgisi kayıtlı resim dosyalarından gelir, yeni kayıt yok. Serbest boyanmış eski resimler de sayılır; son resmi silinen hayvan yeniden soluklaşır.
- Hayvan gri ve soluk gelir. Kalın fırça altından kendi resmini çıkarır; resmin saydam yeri boya göstermediği için taşma görünmez. Her parmak boyar, avucu ekranda duran çocuk da.
- Biten çizgiler tek bir maske resminde birikir, bir karenin işi boyamanın uzunluğuna bağlı değildir. Açılan pay hayvanın saydam olmayan yerlerinden çıkarılmış küçük bir ızgarada sayılır, ekrandan piksel okunmaz.
- %85'te kalanı kendiliğinden açılır, hayvan zıplar, sesi çalar, resim galeriye kaydolur. Sonra büyük "sıradaki hayvan" düğmesi gelir, ama ancak el 0,9 saniye dinlenince: hâlâ karalayan elin altında belirmez. Aynı hayvan yeniden boyanınca aynı resim ikinci kez kaydolmaz. Yarım bırakılan resim kaydolmaz ve sorulmaz.
- Bitince hayvanın yaşam alanı arkada 1,5 saniyede belirir; galeriye de manzarasıyla kaydolur. Manzaralar sahnedekilerdir, yeni görsel yok.
- Oyunlar sayfasındaki Boyama tahtası alttaki Boya ile aynı yeri açar.
- Yalnızca geri, baştan başla ve gökkuşağı kalem (serbest boya) var. Serbest boya, eski resimler ve dosya adları değişmez.

**Tam ekran reklam.** Sayılar `ad_breaks.dart` içinde yan yana durur.

| Ara | Koşul |
|---|---|
| Hayvanlar sayfasında tur sonundan sonra | Son turdan ve reklamdan beri 15 ses |
| Alt düğmeler arasında geçiş, yaşam alanından veya sahneden dönüş | 10 ses |
| Oyun sonundan çıkış, biten boyamadan sonra ilerlemek | Toplam 2 biten oyun veya boyama, ya da 10 ses |

Hepsinde son reklamdan ve açılıştan beri en az 3 dakika. Her reklam iki sayacı da sıfırlar. Bir saniye içinde aynı karta dokunmak bir ses sayılır.

**Tur sonu** reklamın değil oyunun parçasıdır (`lib/front/round_card.dart`). 15 ses ve 3 dakika dolunca herkese çıkar: reklamı kaldırmış olana, internetsize ve reklamı hazır olmayana da. En sık 3 dakikada bir gelir. Son sesin ve adın bitmesi ve bir saniye hiç dokunulmaması beklenir. Ekranda üç yıldız, el sallayan bir hayvan ve turda dinlenen hayvanlar (en çok 10) vardır; cihazın sesi "Harika!" der, ad okuma kapalıysa ses yoktur. İlk saniyede dokunma almaz, en az 1,5 saniye görünür; sonra dokununca veya 4 saniyede kendiliğinden kapanır. Çocuk aynı kaydırma yerinde devam eder.

Reklam yalnızca bu ekranın arkasından, hazırsa ve parmak 0,8 saniyedir ekrana değmiyorsa gelir; durmadan dokunan çocuğa gelmez, sayacı kalır. Öbür aralarda da reklam doğrudan dokunuşla açılmaz, önce kısa bir mola kartı gelir (`breakThen`). Oyun sonunda da öyle (uygulama sahibi, 26 Aralık 2026): sonuç ekranı, kart, reklam, sonra düğmenin götürdüğü yer. "Tekrar oyna"ya basan çocuk yeniden basmaz; reklam yoksa kart da yoktur. `AdBreaks.roundAds` tek sabittir: kapatılınca tur sonu reklamı ve tur sonu ekranı birlikte kalkar; istenirse ekran `rounds` ile reklamsız bırakılır.

**Google'ın kuralları** (sayfalar 26 Aralık 2026'da okundu; yorum bizimdir, kesin hüküm değildir):

| Sayfa | Bizi ilgilendiren |
|---|---|
| [AdMob 6201362](https://support.google.com/admob/answer/6201362) | Tam ekran reklam doğal aralarda olmalı: sayfalar, aşamalar veya bölümler arasında. Kullanıcıyı şaşırtmamalı, her iki işlemden sonra birden çok gelmemeli |
| [AdMob 6201350](https://support.google.com/admob/answer/6201350) | Sık dokunulan uygulamada içerik bitince reklamdan önce kısa bir bekleme öneriliyor; reklam önceden yüklenmeli |
| [Play 12271244](https://support.google.com/googleplay/android-developer/answer/12271244) | Kullanıcı bir işin ortasındayken beklenmedik tam ekran reklam yasak. Puan ekranı veya bölüm sonundan sonra gelene izin var |

Yorumumuz: turun kendisi bir aşama, sonu da puan ekranı gibi bir aşama sonu olduğu için bu düzen kurallara aynı sayfanın ortasında açılan bir reklamdan daha yakın. Çocuk aynı sayfada kaldığı için risk sıfır değil. Google itiraz ederse `roundAds` kapatılır, öbür aralar kalır.

**Karar (uygulama sahibi, 26 Aralık 2026 akşamı):** tur sonu ekranı ve arkasındaki reklam 15 ses ve 3 dakika ile kalır.

Bant ana ekranda en üsttedir, kartlardan ve alt düğmelerden en az 32 dp uzakta. Boyama tuvalinde ve sahnede bant yok.

**A durağı ölçümleri (26 Aralık, Android 16 emülatörü).**

| Konu | Sonuç |
|---|---|
| Parmağın değmesinden sesin başlamasına | Ekran kartlı emülatörde 60 ms süren dokunuşta 109-134 ms, 100 ms sürende 162-195 ms. Ses kalkan parmakla başlar, yoksa kaydırma ses çalardı |
| Parmağın kalkmasından sesin başlamasına | Ekran kartlı emülatörde 41-95 ms. 2 çekirdekli, ekran kartsız emülatörde 97-311 ms; orada soğuk açılıştan sonraki ilk dokunuş 97-257 ms. 100 ms hedefi zayıf emülatörde tutmuyor, telefonda ölçülmedi |
| Ekran kartsız, 2 çekirdek, 2 GB: hayvanlar sayfasını kaydırma, hayvan çağırma, boyama seçme | Üç ölçümde saniyede 53-57, 50-55, 51-58 kare. Eski liste 59. Ölçümler birbirinden %5 kadar sapıyor |
| Ekran kartlı emülatörde aynı sayfalar | 58-60 kare |
| Ekran kartsız emülatörde yeni boyama | 60 çizgi sonra 51-52 kare, uzadıkça yavaşlamıyor. Katmansız çizime geçmeden önce 33-35'ti |
| Aynı emülatörde serbest boyama | 57 kare; 60 çizgi sonra 47, uzadıkça yavaşlıyor. Değiştirilmedi |
| 512 piksellik resmin tuvalde büyümesi | Telefonda 1,8-2,7 kat, tablette 4,1 kat. Tablette yumuşak görünür |
| Kendiliğinden kaydolan resim | 600x720 piksel, 230-270 KB. 153 hayvanın hepsi yaklaşık 40 MB. B durağında manzarayla 480x576; aslan 338 KB, buna göre hepsi yaklaşık 50 MB |

**B durağı ölçümleri (26 Aralık, Android 16 emülatörü).**

| Konu | Sonuç |
|---|---|
| Sesi tahmin et: dokunuştan ilk hayvan sesine | Cihazın sesiyle Türkçe, Almanca, Hintçe, Arapça, internetsiz de 3,5-5,2 saniye: okuma 1,2-2,6. saniyede başlıyor, hayvan okuma bitince 0,05 saniyede ses çıkarıyor. Ses motoru olmayan cihazda 3,7 saniye. Patiye basınca beklemeden çalar |
| Bandın bellek payı | Ana ekran açıldıktan 45 saniye sonra, üçer ölçüm: bantla 176-181 MB, reklamlar kaldırılmışken 121-122 MB. Yaklaşık 56 MB (PSS), reklamla gelen WebView dahil |
| Resimlerin bellek payı | Emülatörde resimler bilgisayarın ekran kartında durduğu için ölçülemiyor. Telefonda 26 Aralık'ta: önbellek 100 MB'tan 50'ye inince ortalama 33 MB, 50'den 25'e inince 17 MB daha az |
| Önbellek, yeni sayfalarla | Hayvanlar sayfasında aynı anda 24, boyama seçmede 36 resim kullanılıyor; 25 MB'lık sınıra da sığıyorlar. 50 MB sınırı kaldı. Telefonda yeniden ölçülmedi |
| 2 GB, arkada, sekiz uygulama açılınca (Ayarlar, Saat, Kişiler, Chrome, Fotoğraflar, Haritalar, YouTube, Takvim) | 2.0 ve 1.7.2 ikişer denemede kapanmadı, 0,7-1,2 saniyede kaldığı yere döndü. 3 GB'ta 2.0 bir denemede aynı |
| 2 GB, bellek yapay doldurulunca | 1.7.2 iki denemede 800 ve 1000 MB'ta, 2.0 dört denemede 900-1100 MB'ta sistemce kapatıldı. 3 GB'ta 1200 MB'a kadar kapanmadı. Dönünce 1,4-2,8 saniyede ana ekrandan açıldı |
| Ekran kartsız, 2 çekirdek, 2 GB: A ve B durağının paketleri art arda, 17 sayfa | B'de hiçbir sayfa belirgin yavaş değil: ilk dört sayfada 38-48 kare, A'da 40-50. Bilgisayar o sırada başka işler de yaptığı için sayılar yukarıdaki A ölçümleriyle karşılaştırılamaz |
| Boyamanın ortasında arkada kapatılınca | Kayıtlar tam. Yarım boyama kaydolmuyor, 1.7.2'deki gibi |

Bu emülatörde ekran kartı belleği sayılmaz; gerçek telefonda sınır daha erken gelebilir.

**Örnek kullanımda tam ekran reklam.** Gerçek kural koduyla hesaplandı, reklam her istendiğinde hazır sayıldı. Yeni düzende 7 saniyede bir ses; 1.7.2'de her hayvan 17 saniye; `feat/2.0`'da bir alanda 6 hayvan, sonra haritaya dönüş.

| Çocuk | 5 dakika | 10 dakika |
|---|---|---|
| 1.7.2 | 1 | 2 |
| `feat/2.0`, haritaya dönen | 1 | 2 |
| `feat/2.0`, sahneden hiç çıkmayan | 0 | 0 |
| Yeni düzen, 7 veya 12 saniyede bir dinleyen | 1 | 3 |
| Yeni düzen, 1.7.2'deki gibi 17 saniyede bir dinleyen | 1 | 2 |
| Yeni düzen, dinleyen ve boyayan | 1 | 2 |
| Yeni düzen, yalnızca boyayan | 1 | 3 |
| Yeni düzen, yalnızca oynayan | 1 | 2 |
| Yeni düzen, hiç durmadan basan | 0 | 0 |

**Dokunma kuralı taraması.** A durağında eski sayfalarda bulunanlar ve B durağındaki durumları:

| Sayfa | A durağında | B durağından sonra |
|---|---|---|
| Sahne | Kitap, palet, mikrofon 48 dp; geri ve kalp 52 dp; en yakın ikisi 5 dp | Hepsi en az 64 dp, 12 dp arayla. Küçük telefonda bilgi yazısı araçlara yer bırakır. En geniş hayvan ekranın %80'i yerine %74'ü kadar geniş |
| Keşfet | Bugün ve Albüm kenarsız, 8 dp arayla | Beyaz kenarlı, 12 dp arayla; yer tabelası da kenarlı. Üst sıra, bant ve bulut aynı |
| Yaşam alanı | Hayvanlar kenarsız ve bitişik | Ad tahtaları kenarlı, aralar 12 dp |
| Yarışma | Şıklar ve hoparlörler 48 dp, 6 dp arayla; soru okunmuyor | 64 dp, 12 dp arayla; soru ve sesi kendiliğinden gelir |
| Yarışma başlangıcı | Başla 55 dp; anlatım yalnızca düğmeyle | 64 dp ve üstü; kendiliğinden anlatır, iki hoparlör yerine bir |
| Sesi tahmin et, Karşılaştır | Kenarsız, ne yapılacağı söylenmiyor | Kenarlı, söyleniyor. Karşılaştır'ın başında iki büyük kart sayfayı doldurur |
| Albüm | Çıkartmalar bitişik; sekmeler 48x51, kapılar 54 dp | Çıkartmalar ayrı kartlar; sekme ve kapılar 64 dp |
| Hayvan bilgisi, günün hayvanı | Hoparlörler 48 dp | Bilgi satırının tamamı düğme, hoparlör 64 dp |
| Favoriler, rozetler | Kalpler 48 dp, ipucu 56x50 | 64 dp |
| Serbest boyama | 48-56 dp, renkler bitişik | 64 dp, 12 dp arayla. Tuval 36 dp kısaldı; yatık telefonda araçlar yanlara geçti, tuval 132 yerine 238 dp yüksek |
| Oyunlar, alt sayfalar | Kahverengi kenar; geri 52 dp | Beyaz kenar; geri en az 64 dp |

**Bilinen.** Bir hayvanı ana ekranda dinleyip sahnesini açmak iki dinleme sayılıyor. Grup düğmeleri banttan 16 dp uzakta; 32 dp yalnızca kartlar ve alt düğmeler için sağlanıyor.

**Duraklar.** A: ana ekran, alt düğmeler ve boyama emülatörde çalışır; görüntüler, iki kayıt ve sayfa taramasının listesi gönderilir. B: beğenilirse öbür sayfalar, bütün testler, yeni deneme paketi.

## Okuyan ses (27 Aralık 2026)

**İstek.** Uygulama sahibi 2.0'ı denedi; telefonun okuyan sesi çok yapay geldi. Bütün okumalar, dinleyip seçtiği seslerle kaydediliyor. Önce yalnızca Türkçe; öbür yedi dil, Türkçe telefonda dinlenip beğenildikten sonra.

**Kapsam.** Adlar, üç bilgi, yaşadığı yer, yediği ve büyüklüğü, yarışmanın soruları ve şıkları, oyunların anlatımı, kutlama, kısa notlar, günün keşfi. Türkçede 703 ayrı metin, 28 dakika ses. "Daha fazlası" altındaki altı satır kapsam dışında; onları telefonun sesi okur, karar bekleniyor.

**Nasıl çalışır.** `NameReader` her sayfada tek okuyucudur ve dışarıya davranışı değişmedi: durma, süre sınırı, bitince haber verme. İçeride önce kayıt aranır (`Voices`), telefonun sesi yalnızca kayıt yoksa ya da çalınamazsa konuşur. Kayıt, ekrandaki metnin kendisiyle bulunur: metin değişirse eski ses okunmaz. Kayıtlar uygulamanın ses düzeyine uyar; telefonun sesi buna uymuyordu.

**Okunuş.** Rakam, birim ve kısaltma geçen metinler sese ayrı yazıldı (`tool/voice/spoken/tr.json`, 78 metin), ekrandaki yazı değişmedi.

**Yarışma sonucu.** "5 sorudan 4 doğru" gibi sayılı cümleler okunmuyor, ekranda duruyor. Okunan: "Yarışma tamamlandı!", başarı %70 ve üstündeyse ardından "Harika!".

**Biçim.** Opus, tek kanal, 24 kbit/sn: Türkçe 5,65 MB. 32 kbit/sn ölçümde yalnızca az daha yakın (1,8 MB fazlası var).

**Dile göre bölünmüş paket.** Araştırıldı, uygulanmadı. Android tarafındaki `assets/voice#lang_tr` klasörü pakette ayrı parçaya (`base-tr.apk`) gidiyor; bir deneme uygulamasının paketinde bundletool ile görüldü. Flutter böyle adlı klasörü kabul etmiyor, dosyaların Android klasörüne konması ve yerel koddan okunması gerekir. Dili uygulama içinden değiştiren kullanıcının dili telefonda bulunmayabilir; o dil Play'den ayrıca istenmeli (`play:feature-delivery`, yeni paket) ve gelene kadar telefonun sesi okumalı.

Kaynak, ses kimlikleri ve kayıt adımları: `docs/credits/voice.md`.

## 2.1 için oyun fikirleri

**İz sürme:** pati izlerini takip et, sahibini bul. **Çalıda kim var:** ses bir çalıdan gelir, doğru çalıya dokununca hayvan çıkar. **Kim ne yer:** yiyeceği doğru hayvana sürükle (bilgisi kodda hazır). **Evine götür:** kaybolan hayvanı kendi alanına taşı. **Gece feneri:** karanlıkta sesini duyduğun hayvanı bul.
