# Ses doğruluğu raporu – 1.7.0 (23.12.2026)

## Sonuç

- 153 hayvanın hepsinde ses var. Öncesinde 106 hayvanda vardı.
- 97 ses gerçek kayıt, 56 ses OpenSpeaker (ElevenLabs) ile üretildi.
- Üretilenlerin 46 tanesi yeni, 10 tanesi yanlış, anlaşılmaz veya telefonda duyulmayan eski kaydın yerine geçti.
- Uygulama sahibi 56 yapay sesin hepsini ve 15 kaydı dinledi, 9 yapay sesi beğenmedi. Yeniden üretilenlerden 8'ini kulakla seçti. **Ceylanın son sesini henüz kimse dinlemedi.**
- Aşağıdaki sayılar ölçümdür, kanıt değildir.

## Nasıl ölçüldü

Her ses üç şekilde sıralandı. 1 en iyi, 153 en kötü.

1. **Kayıt sırası:** ses, 153 hayvanın gerçek doğa kayıtlarıyla (iNaturalist) karşılaştırıldı.
2. **Ad sırası:** BioLingual modeli sesi 153 hayvan adıyla eşleştirdi.
3. **İkinci model:** aynı soru LAION CLAP modeline soruldu.

Modeller yaygın hayvanları iyi, nadir hayvanları kötü tanır. Gerçek kayıtlar bile bazen 40. sıradan aşağı düşer.

| Grup | Kayıt sırası (ortanca) | Ad sırası (ortanca) | İkinci model (ortanca) |
|---|---|---|---|
| Değiştirilen 10 ses, önce | 57 | 48 | 22 |
| Değiştirilen 10 ses, sonra | 2,5 | 2 | 9,5 |
| Yeni eklenen 47 ses | 8 | 34 | 28 |
| Bütün uygulama, önce (106) | 2 | 3,5 | 6,5 |
| Bütün uygulama, sonra (153) | 4 | 5 | 14 |

En az bir ölçümde ilk 10'a giren ses: 126 / 153.
Bütün uygulamanın ortancası, eklenen 47 hayvan çoğunlukla zor tanınan türler olduğu için yükseldi.

## Değiştirilen kayıtlar

Eski dosyalar git geçmişinde durur. Bir kısmı Kasım ayında onaylanmıştı.

| Hayvan | Önce (kayıt/ad/ikinci) | Sonra | Neden |
|---|---|---|---|
| Aslan | 1/1/1 | 1/1/1 | Kayıt doğruydu ama telefonda diğer seslerden 19 dB kısıktı; yükseltince hışırtı kükremeyi bastırdı |
| Fare | 109/5/108 | 46/3/7 | Ultrasonun pesleştirilmiş hâliydi, insanın duyduğu fare sesi değildi |
| Japon makağı | 46/131/148 | 11/5/153 | Türle eşleşmeyen laboratuvar sesiydi |
| Kanarya | 75/30/1 | 1/1/2 | Tek ıslıktı, kanarya ötüşü değildi |
| Maymun | 103/91/31 | 2/20/24 | Resimdeki uluyan maymunun sesiyle eşleşmedi |
| Puma | 54/66/12 | 13/65/32 | Motor sesine benziyordu, telefonda neredeyse duyulmuyordu, türü ve lisansı doğrulanmamıştı |
| Tilki | 32/8/69 | 1/1/5 | Karga gibi duyuluyordu |
| Yaban domuzu | 86/8/5 | 6/1/6 | İnsan konuşması ve kuş gibi duyuluyordu |
| Yunus | 37/87/13 | 3/72/20 | Kırıcı matkap gibi duyuluyordu, ıslık yoktu |
| İbibik | 60/70/71 | 1/1/12 | İbibik ötüşüyle eşleşmedi |

## Yeni eklenen sesler

Afrika mandası, Afrika yaban köpeği, Ardıç kuşu, Armadillo, Bukalemun, Ceylan, Dağ keçisi, Deniz kaplumbağası, Denizatı, Denizyıldızı, Devekuşu, Emu, Gergedan böceği, Geyik böceği, Hamster, Kar leoparı, Kara kaplumbağası, Karınca, Keklik, Koati, Kokarca, Kum kedisi, Kutup tilkisi, Köpekbalığı, Lama, Leopar, Mandril, Misk öküzü, Ok zehri kurbağası, Okapi, Orangutan, Palyaço balığı, Peygamberdevesi, Ren geyiği, Sakallı ejder, Saksağan, Semender, Serval, Sincap maymunu, Tapir, Tarantula, Tarsiyer, Uğur böceği, Çıyan, İguana, Şinşilla.

Su samuru (Motion_S, Freesound 221761, CC BY 4.0) gerçek kayıttır. Kasım ayındaki listede onay bekliyordu.

Şu 9 hayvanın bilinen bir sesi yok ya da çok zayıf. Hareket veya ortam sesi kondu ve hayvan sayfasında öyle yazıyor: Deniz kaplumbağası, Denizyıldızı, Geyik böceği, Kara kaplumbağası, Karınca, Köpekbalığı, Semender, Uğur böceği, Çıyan.

## Dinlendikten sonra yeniden üretilenler

Uygulama sahibi 23.12.2026'da bu 9 sesi beğenmedi. Mandril için notu: "bu köpek sesi".
Her biri için 4–9, toplam 62 yeni aday üretildi. En iyi 3 (orangutanda 4) aday dinleme sayfasına kondu, uygulama sahibi aralarından seçti.
Gergedan böceği, leopar ve orangutanda ölçümün önerdiği değil, başka bir aday seçildi.
Ceylanda hiçbiri beğenilmedi; 13 aday daha üretildi. Öncekilerin çoğu burun püskürtmesiydi, yenisi melemeye yakın.

| Hayvan | Beğenilmeyen (kayıt/ad/ikinci) | Yeni |
|---|---|---|
| Çıyan | –/52/122 | –/29/42 |
| Koati | 34/6/1 | 31/17/7 |
| Ceylan | 33/101/8, sonra 1/25/33 | 17/5/20 |
| Leopar | 7/12/14 | 29/2/10 |
| Mandril | 13/11/151 | 8/62/124 |
| Orangutan | 70/47/4 | 93/57/101 |
| Gergedan böceği | 7/34/22 | 1/55/28 |
| Tapir | 6/16/152 | 14/82/152 |
| Tarsiyer | 39/51/150 | 1/48/148 |

Tapir ve koati ölçümde açıkça daha iyi değil. Orangutanın seçilen sesi ölçümde eskisinden zayıf; kulakla seçildiği için kondu.
Ceylanın yeni sesini sınıflandırıcı koyun melemesi olarak duyuyor. Bu yüzden ses oyunlarında koyun, keçi ve dağ keçisiyle yan yana sorulmaz.

## Aynı kalan, düzeltilen kayıtlar

- Telefonda duyulsun diye yükseltilenler: Doğan, Eşek arısı, Jaguar, Kelebek, Kirpi, Kunduz, Leylek, Opossum, Porsuk, Yusufçuk, Çita.
- Boşluğu, uğultusu veya aşırı yüksekliği giderilenler: Kartal, Panda, Penguen, Sığın, Tukan, Vaşak, Ördek.

## Hâlâ zayıf olanlar

Üç ölçümün hiçbirinde ilk 10'a girmeyenler: Bukalemun, Emu, Fok, Hamster, Jaguar, Kanguru, Kar leoparı, Kara kaplumbağası, Kirpi, Koala, Kızıl panda, Okapi, Oklu kirpi, Opossum, Orangutan, Panda, Puma, Sakallı ejder, Su samuru, Sığın, Tapir, Toy kuşu, Yusufçuk, Zebra, Zürafa, Çıyan, Şinşilla.
Bunların bir kısmı gerçek kayıttır; yeni adaylar açıkça daha iyi çıkmadığı için değiştirilmedi.

Ses kontrolünün şüpheli bulduğu, uygulama sahibinin dinleyip beğendikleri:

- **Lama:** alarm sesi insan gülüşüne benzeyebilir.
- **Emu:** önceki davul sesi ada göre daha iyi eşleşiyordu (4. sıra) ama telefon hoparlöründe duyulmuyordu. Yerine homurtu kondu: duyuluyor, eşleşmesi zayıf (68/51/86).
- **Ren geyiği:** homurtu; türe özgü olduğu doğrulanamadı.
- **Uğur böceği:** kanat vızıltısı fışırtı gibi duyulabilir.
- **Su samuru:** modeller kuş sesine yakın buldu.
- **Deniz kaplumbağası:** nefes sesi patlama gibi duyulabilir.

## Hâlâ kısık olanlar

Telefon hoparlöründe ortanca sesten 5–7 dB kısık kalanlar: Denizatı, Doğan, Kelebek, Yusufçuk, Jaguar, Çita, Su aygırı, Serçe.
Tepe noktaları zaten sınırda. Daha fazla yükseltmek sesi bozar.

## Lisansı veya türü doğrulanmamış kayıtlar

Mors, Sığın, Opossum, Kutup ayısı, Kızıl panda, Pelikan ve Toy kuşu Kasım ayında bu bilinerek onaylandı.
Kaynak sayfaları ve yazarları kayıtlı, ama lisans veya tür kaynağında doğrulanamadı.

## Kaynağı bilinmeyen eski sesler

Şu 20 ses uygulamanın ilk sürümlerinden kaldı. Kaynağı ve lisansı kayıtlı değil: Arı, Ayı, Balina, Deve, Domuz, Fil, Goril, Horoz, Kanguru, Koala, Kurt, Köpek, Penguen, Timsah, Yılan, Zebra, Zürafa, Çita, Ördek, İnek.
Bu yüzden uygulamadaki kaynaklar sayfasında da görünmüyorlar.

## Denetim

- Ayrı bir denetçi 153 sesin hepsini teknik olarak ölçtü ve genel ses sınıflandırıcısından geçirdi. Emu, uğur böceği ve ren geyiği yeniden üretildi; boşluk, uğultu, patlama ve ani başlangıç kusurları giderildi. Lama, denizatı ve kısık kayıtlar olduğu gibi kaldı.
- Yapılmayanlar: insan kulağıyla dinleme, kuşlar için BirdNET, tür uzmanı görüşü.

## Bütün sesler

| Hayvan | Kayıt | Ad | İkinci model | Tür |
|---|---|---|---|---|
| Afrika mandası | 5 | 4 | 2 | üretildi |
| Afrika yaban köpeği | 31 | 1 | 5 | üretildi |
| Alpaka | 87 | 15 | 10 | kayıt |
| Ardıç kuşu | 1 | 1 | 3 | üretildi |
| Armadillo | 4 | 7 | 118 | üretildi |
| Arı | 1 | 1 | 1 | kayıt |
| Aslan | 1 | 1 | 1 | üretildi |
| At | 3 | 17 | 2 | kayıt |
| Ayı | 10 | 45 | 28 | kayıt |
| Ağaçkakan | 1 | 1 | 1 | kayıt |
| Ağustos böceği | 1 | 1 | 1 | kayıt |
| Babun | 2 | 3 | 76 | kayıt |
| Balina | 7 | 6 | 1 | kayıt |
| Baykuş | 3 | 2 | 19 | kayıt |
| Beç tavuğu | 1 | 1 | 2 | kayıt |
| Bizon | 1 | 8 | 30 | kayıt |
| Bukalemun | 124 | 92 | 97 | üretildi |
| Bülbül | 1 | 1 | 1 | kayıt |
| Bıldırcın | 1 | 1 | 52 | kayıt |
| Ceylan | 17 | 5 | 20 | üretildi |
| Cırcır Böceği | 1 | 1 | 1 | kayıt |
| Dağ keçisi | 5 | 6 | 129 | üretildi |
| Deniz kaplumbağası | 4 | 38 | 40 | üretildi (hareket) |
| Denizatı | 1 | 51 | 16 | üretildi |
| Denizyıldızı | – | 36 | 7 | üretildi (hareket) |
| Deve | – | 23 | 8 | kayıt |
| Devekuşu | 2 | 50 | 16 | üretildi |
| Dingo | 1 | 2 | 3 | kayıt |
| Domuz | 2 | 1 | 1 | kayıt |
| Doğan | 1 | 2 | 1 | kayıt |
| Emu | 68 | 51 | 86 | üretildi |
| Eşek | 15 | 20 | 4 | kayıt |
| Eşek arısı | 2 | 4 | 2 | kayıt |
| Fare | 46 | 3 | 7 | üretildi |
| Fil | 32 | 16 | 1 | kayıt |
| Flamingo | 11 | 2 | 5 | kayıt |
| Fok | 21 | 18 | 57 | kayıt |
| Gergedan | 100 | 3 | 1 | kayıt |
| Gergedan böceği | 1 | 55 | 28 | üretildi |
| Geyik | 1 | 1 | 27 | kayıt |
| Geyik böceği | 6 | 4 | 15 | üretildi (hareket) |
| Gibon | 5 | 11 | 46 | kayıt |
| Goril | 73 | 21 | 3 | kayıt |
| Guguk Kuşu | 1 | 1 | 1 | kayıt |
| Güvercin | 1 | 1 | 2 | kayıt |
| Hamster | – | 121 | 111 | üretildi |
| Hindi | 2 | 1 | 1 | kayıt |
| Horoz | 1 | 1 | 1 | kayıt |
| Jaguar | 23 | 21 | 54 | kayıt |
| Japon makağı | 11 | 5 | 153 | üretildi |
| Kakadu | 1 | 1 | 2 | kayıt |
| Kanarya | 1 | 1 | 2 | üretildi |
| Kanguru | 18 | 71 | 86 | kayıt |
| Kaplan | 4 | 6 | 1 | kayıt |
| Kapuçin maymunu | 2 | 9 | 102 | kayıt |
| Kar leoparı | – | 95 | 54 | üretildi |
| Kara kaplumbağası | 113 | 107 | 15 | üretildi (hareket) |
| Karga | 1 | 1 | 1 | kayıt |
| Kartal | 1 | 1 | 26 | kayıt |
| Karınca | 10 | 52 | 7 | üretildi (hareket) |
| Kaz | 1 | 1 | 1 | kayıt |
| Kedi | 9 | 1 | 4 | kayıt |
| Keklik | 2 | 10 | 67 | üretildi |
| Kelebek | 5 | 21 | 17 | kayıt |
| Keçi | 1 | 2 | 2 | kayıt |
| Kirpi | 15 | 15 | 39 | kayıt |
| Kivi | 1 | 1 | 13 | kayıt |
| Koala | 26 | 40 | 57 | kayıt |
| Koati | 31 | 17 | 7 | üretildi |
| Kokarca | 5 | 76 | 106 | üretildi |
| Koyun | 12 | 1 | 1 | kayıt |
| Kum kedisi | – | 1 | 26 | üretildi |
| Kunduz | 1 | 49 | 76 | kayıt |
| Kurbağa | 26 | 3 | 1 | kayıt |
| Kurt | 5 | 1 | 1 | kayıt |
| Kutup ayısı | 118 | 6 | 5 | kayıt |
| Kutup tilkisi | 3 | 2 | 34 | üretildi |
| Kuğu | 1 | 1 | 18 | kayıt |
| Köpek | 1 | 1 | 2 | kayıt |
| Köpekbalığı | 46 | 49 | 9 | üretildi (hareket) |
| Kızıl panda | – | 47 | 34 | kayıt |
| Lama | 4 | 38 | 54 | üretildi |
| Lemur | 2 | 77 | 126 | kayıt |
| Leopar | 29 | 2 | 10 | üretildi |
| Leylek | 1 | 1 | 25 | kayıt |
| Mandril | 8 | 62 | 124 | üretildi |
| Martı | 1 | 1 | 3 | kayıt |
| Maymun | 2 | 20 | 24 | üretildi |
| Mirket | – | 7 | 27 | kayıt |
| Misk öküzü | – | 8 | 11 | üretildi |
| Mors | – | 9 | 113 | kayıt |
| Muhabbet kuşu | 1 | 1 | 3 | kayıt |
| Ok zehri kurbağası | 4 | 1 | 2 | üretildi |
| Okapi | – | 128 | 105 | üretildi |
| Oklu kirpi | 85 | 103 | 131 | kayıt |
| Opossum | 26 | 14 | 106 | kayıt |
| Orangutan | 93 | 57 | 101 | üretildi |
| Palyaço balığı | – | 31 | 2 | üretildi |
| Panda | – | 20 | 44 | kayıt |
| Papağan | 1 | 1 | 7 | kayıt |
| Pelikan | 3 | 10 | 94 | kayıt |
| Penguen | 1 | 1 | 32 | kayıt |
| Peygamberdevesi | 8 | 30 | 53 | üretildi |
| Porsuk | 4 | 45 | 51 | kayıt |
| Puma | 13 | 65 | 32 | üretildi |
| Rakun | 1 | 1 | 14 | kayıt |
| Ren geyiği | – | 43 | 6 | üretildi |
| Sakallı ejder | – | 115 | 66 | üretildi |
| Saksağan | 1 | 2 | 16 | üretildi |
| Semender | 77 | 5 | 141 | üretildi (hareket) |
| Serval | – | 3 | 59 | üretildi |
| Serçe | 1 | 1 | 1 | kayıt |
| Sincap | 2 | 1 | 20 | kayıt |
| Sincap maymunu | 9 | 45 | 31 | üretildi |
| Su aygırı | 4 | 4 | 6 | kayıt |
| Su samuru | 28 | 85 | 20 | kayıt |
| Sülün | 1 | 4 | 19 | kayıt |
| Sırtlan | 1 | 16 | 5 | kayıt |
| Sığın | 67 | 11 | 49 | kayıt |
| Sığırcık | 1 | 1 | 1 | kayıt |
| Tapir | 14 | 82 | 152 | üretildi |
| Tarantula | 56 | 7 | 10 | üretildi |
| Tarsiyer | 1 | 48 | 148 | üretildi |
| Tavuk | 10 | 1 | 1 | kayıt |
| Tavus Kuşu | 1 | 1 | 1 | kayıt |
| Tavşan | 133 | 10 | 3 | kayıt |
| Tilki | 1 | 1 | 5 | üretildi |
| Timsah | 4 | 5 | 27 | kayıt |
| Toy kuşu | 46 | 27 | 142 | kayıt |
| Tukan | 47 | 2 | 17 | kayıt |
| Turna | 2 | 2 | 146 | kayıt |
| Uğur böceği | 5 | 23 | 11 | üretildi (hareket) |
| Vaşak | 6 | 11 | 8 | kayıt |
| Yaban domuzu | 6 | 1 | 6 | üretildi |
| Yalıçapkını | 1 | 1 | 84 | kayıt |
| Yunus | 3 | 72 | 20 | üretildi |
| Yusufçuk | 71 | 31 | 12 | kayıt |
| Yılan | 1 | 1 | 2 | kayıt |
| Zebra | 20 | 110 | 38 | kayıt |
| Zürafa | – | 34 | 14 | kayıt |
| Çalı çekirgesi | 1 | 1 | 2 | kayıt |
| Çekirge | 1 | 1 | 6 | kayıt |
| Çita | 106 | 85 | 3 | kayıt |
| Çobanaldatan | 1 | 1 | 5 | kayıt |
| Çöl tilkisi | – | 5 | 73 | kayıt |
| Çıyan | – | 29 | 42 | üretildi (hareket) |
| Ördek | 1 | 1 | 1 | kayıt |
| İbibik | 1 | 1 | 12 | üretildi |
| İguana | 87 | 6 | 114 | üretildi |
| İnek | 38 | 1 | 3 | kayıt |
| İspinoz | 1 | 1 | 3 | kayıt |
| Şempanze | 2 | 5 | 2 | kayıt |
| Şinşilla | 30 | 34 | 21 | üretildi |
