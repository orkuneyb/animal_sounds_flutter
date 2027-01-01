"""Adds the picture-fact and group texts to the eight translation files.

Usage (from the project root):
    python scripts/i18n/ui_keys.py

Safe to run again: existing keys are overwritten with the values below, every
other key and the file formatting are left as they are.
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
DIR = ROOT / "assets" / "translations"

# key: (en, tr, ru, pt, hi, es, ar, de)
LANGS = ["en-US", "tr-TR", "ru-RU", "pt-BR", "hi-IN", "es-ES", "ar-SA", "de-DE"]
KEYS = {
    "group_farm": ("Farm", "Çiftlik", "Ферма", "Fazenda", "खेत", "Granja", "المزرعة", "Bauernhof"),
    "group_wild": ("Wild", "Vahşi", "Дикие", "Selvagens", "जंगली", "Salvajes", "البرية", "Wildtiere"),
    "group_birds": ("Birds", "Kuşlar", "Птицы", "Aves", "पक्षी", "Aves", "الطيور", "Vögel"),
    "group_water": ("Water", "Su", "Вода", "Água", "पानी", "Agua", "الماء", "Wasser"),
    "group_small": ("Tiny", "Minikler", "Малыши", "Pequenos", "नन्हे", "Pequeños", "الصغار", "Winzige"),
    "home_farm": ("Farm", "Çiftlik", "Ферма", "Fazenda", "खेत", "Granja", "المزرعة", "Bauernhof"),
    "home_house": ("Home", "Ev", "Дом", "Casa", "घर", "Casa", "البيت", "Zuhause"),
    "home_savanna": ("Savanna", "Savan", "Саванна", "Savana", "सवाना", "Sabana", "السافانا", "Savanne"),
    "home_forest": ("Forest", "Orman", "Лес", "Floresta", "जंगल", "Bosque", "الغابة", "Wald"),
    "home_jungle": ("Jungle", "Yağmur ormanı", "Джунгли", "Selva", "वर्षावन", "Selva", "الأدغال", "Dschungel"),
    "home_sea": ("Sea", "Deniz", "Море", "Mar", "समुद्र", "Mar", "البحر", "Meer"),
    "home_ice": ("Ice", "Buzullar", "Льды", "Gelo", "बर्फ़", "Hielo", "الجليد", "Eis"),
    "home_desert": ("Desert", "Çöl", "Пустыня", "Deserto", "रेगिस्तान", "Desierto", "الصحراء", "Wüste"),
    "home_lake": ("Lake", "Göl", "Озеро", "Lago", "झील", "Lago", "البحيرة", "See"),
    "home_mountain": ("Mountains", "Dağlar", "Горы", "Montanhas", "पहाड़", "Montañas", "الجبال", "Berge"),
    "home_meadow": ("Meadow", "Çayır", "Луг", "Campo", "घास का मैदान", "Pradera", "المرج", "Wiese"),
    "home_city": ("City", "Şehir", "Город", "Cidade", "शहर", "Ciudad", "المدينة", "Stadt"),
    "food_grass": ("Grass", "Ot", "Трава", "Capim", "घास", "Hierba", "العشب", "Gras"),
    "food_plants": ("Plants", "Bitkiler", "Растения", "Plantas", "पौधे", "Plantas", "النباتات", "Pflanzen"),
    "food_meat": ("Meat", "Et", "Мясо", "Carne", "मांस", "Carne", "اللحم", "Fleisch"),
    "food_fish": ("Fish", "Balık", "Рыба", "Peixe", "मछली", "Pescado", "السمك", "Fisch"),
    "food_insects": ("Insects", "Böcekler", "Насекомые", "Insetos", "कीड़े", "Insectos", "الحشرات", "Insekten"),
    "food_seeds": ("Seeds", "Tohumlar", "Семена", "Sementes", "बीज", "Semillas", "البذور", "Körner"),
    "food_fruit": ("Fruit", "Meyve", "Фрукты", "Frutas", "फल", "Fruta", "الفاكهة", "Obst"),
    "food_nectar": ("Nectar", "Çiçek özü", "Нектар", "Néctar", "फूलों का रस", "Néctar", "الرحيق", "Nektar"),
    "food_everything": ("Everything", "Her şey", "Всё подряд", "De tudo", "सब कुछ", "De todo", "كل شيء", "Alles"),
    "size_smaller": ("Smaller than you", "Senden küçük", "Меньше тебя", "Menor que você", "तुमसे छोटा", "Más pequeño que tú", "أصغر منك", "Kleiner als du"),
    "size_same": ("About your size", "Senin kadar", "Примерно как ты", "Do seu tamanho", "तुम्हारे जितना", "De tu tamaño", "بحجمك تقريبًا", "So groß wie du"),
    "size_bigger": ("Bigger than you", "Senden büyük", "Больше тебя", "Maior que você", "तुमसे बड़ा", "Más grande que tú", "أكبر منك", "Größer als du"),
    "info_lives": ("Where I live", "Nerede yaşarım", "Где я живу", "Onde eu moro", "मेरे रहने की जगह", "Dónde vivo", "أين أعيش", "Wo ich wohne"),
    "info_eats": ("What I eat", "Ne yerim", "Что я ем", "O que eu como", "मेरा खाना", "Qué como", "ماذا آكل", "Was ich fresse"),
    "info_size": ("How big I am", "Ne kadar büyüğüm", "Какого я размера", "Qual é o meu tamanho", "मेरा आकार", "Cómo soy de grande", "كم حجمي", "Wie groß ich bin"),
    "info_more": ("More details", "Daha fazla bilgi", "Подробнее", "Mais detalhes", "और जानकारी", "Más detalles", "تفاصيل أكثر", "Mehr Details"),
    "animal_info": ("Learn", "Öğren", "Узнать", "Aprender", "जानो", "Aprender", "تعلّم", "Lernen"),
    "sound_credits": ("Sources and licences", "Kaynaklar ve lisanslar", "Источники и лицензии", "Fontes e licenças", "स्रोत और लाइसेंस", "Fuentes y licencias", "المصادر والتراخيص", "Quellen und Lizenzen"),
    "sound_credits_note": ("Thank you to the people and institutions whose sound recordings are used in this app. The sounds were shortened and their volume adjusted. Some sounds were generated with AI because there was no suitable recording.", "Ses kayıtları bu uygulamada kullanılan kişi ve kurumlara teşekkür ederiz. Sesler kısaltıldı ve seviyeleri ayarlandı. Uygun kaydı bulunmayan bazı sesler yapay zekâ ile üretildi.", "Спасибо людям и организациям, чьи звукозаписи используются в этом приложении. Звуки укорочены, их громкость выровнена. Некоторые звуки созданы с помощью ИИ, потому что подходящей записи не нашлось.", "Obrigado às pessoas e instituições cujas gravações de som são usadas neste aplicativo. Os sons foram encurtados e o volume ajustado. Alguns sons foram gerados por IA porque não havia uma gravação adequada.", "उन लोगों और संस्थाओं का धन्यवाद जिनकी ध्वनि रिकॉर्डिंग इस ऐप में इस्तेमाल हुई हैं। ध्वनियाँ छोटी की गईं और उनका स्तर ठीक किया गया। कुछ ध्वनियाँ एआई से बनाई गई हैं, क्योंकि उनकी कोई उपयुक्त रिकॉर्डिंग नहीं मिली।", "Gracias a las personas e instituciones cuyas grabaciones de sonido se usan en esta aplicación. Los sonidos se acortaron y se ajustó su volumen. Algunos sonidos se generaron con IA porque no había una grabación adecuada.", "شكرًا للأشخاص والمؤسسات الذين نستخدم تسجيلاتهم الصوتية في هذا التطبيق. قُصّرت الأصوات وضُبط مستواها. بعض الأصوات مُولَّدة بالذكاء الاصطناعي لعدم وجود تسجيل مناسب.", "Danke an die Menschen und Einrichtungen, deren Tonaufnahmen in dieser App verwendet werden. Die Töne wurden gekürzt und in der Lautstärke angepasst. Einige Töne wurden mit KI erzeugt, weil es keine passende Aufnahme gab."),
    "credit_photo": ("Photo", "Fotoğraf", "Фото", "Foto", "तस्वीर", "Foto", "الصورة", "Foto"),
    "sound_coming_soon": ("Sound coming soon", "Sesi yakında", "Звук скоро появится", "Som em breve", "आवाज़ जल्द आएगी", "El sonido llegará muy pronto", "الصوت قريبًا", "Ton kommt bald"),
    "credit_sound": ("Sound", "Ses", "Звук", "Som", "ध्वनि", "Sonido", "الصوت", "Ton"),
    "movement_sound": ("Movement sound", "Hareket sesi", "Звук движения", "Som de movimento", "चलने-फिरने की आवाज़", "Sonido de movimiento", "صوت الحركة", "Bewegungsgeräusch"),
    "ai_generated_sound": ("AI-generated", "Yapay zekâ ile üretildi", "Создано с помощью ИИ", "Gerado por IA", "एआई से बनाई गई", "Generado con IA", "مُولَّد بالذكاء الاصطناعي", "KI-generiert"),
    "put_together_sound": ("Put together from several sounds", "Birkaç sesten birleştirildi", "Собрано из нескольких звуков", "Montado a partir de vários sons", "कई आवाज़ों को जोड़कर बनाई गई", "Compuesto de varios sonidos", "مُركَّب من عدة أصوات", "Aus mehreren Geräuschen zusammengesetzt"),
    "notifications_off": ("Notifications are off for this app. Tap here to turn them on.", "Bu uygulamanın bildirimleri kapalı. Açmak için buraya dokun.", "Уведомления этого приложения выключены. Нажми здесь, чтобы включить их.", "As notificações deste aplicativo estão desativadas. Toque aqui para ativá-las.", "इस ऐप की सूचनाएँ बंद हैं। चालू करने के लिए यहाँ टैप करें।", "Las notificaciones de esta aplicación están desactivadas. Toca aquí para activarlas.", "إشعارات هذا التطبيق متوقفة. اضغط هنا لتشغيلها.", "Die Benachrichtigungen dieser App sind ausgeschaltet. Tippe hier, um sie einzuschalten."),
}


def insert(text: str, pairs: dict) -> str:
    """Rewrites or appends top-level keys without touching anything else."""
    data = json.loads(text)
    out = text.rstrip()
    assert out.endswith("}")
    body = out[:-1].rstrip()
    added = []
    for key, value in pairs.items():
        line = f'    {json.dumps(key)}: {json.dumps(value, ensure_ascii=False)}'
        if key in data:
            start = body.index(f'\n    {json.dumps(key)}:')
            end = body.index("\n", start + 1) if "\n" in body[start + 1:] else len(body)
            comma = "," if body[start:end].rstrip().endswith(",") else ""
            body = body[:start] + "\n" + line + comma + body[end:]
        else:
            added.append(line)
    if added:
        body = body + ",\n" + ",\n".join(added)
    result = body + "\n}\n"
    json.loads(result)
    return result


def main() -> None:
    for i, lang in enumerate(LANGS):
        path = DIR / f"{lang}.json"
        pairs = {key: values[i] for key, values in KEYS.items()}
        path.write_text(insert(path.read_text(encoding="utf-8"), pairs),
                        encoding="utf-8", newline="\n")
        print(lang, len(pairs), "keys")


if __name__ == "__main__":
    main()
