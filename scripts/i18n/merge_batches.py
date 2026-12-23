"""Checks the animal texts written in batches and adds the animals to the app.

Usage (from the project root):
    python scripts/i18n/merge_batches.py            check only
    python scripts/i18n/merge_batches.py --apply    check, then add

Each scripts/i18n/new_animals/batches/batch_<n>.json holds, for some
animals, the picture traits ("traits") and the ten texts in eight languages
("texts"). The check makes sure nothing is missing or empty, the units are
ones the app can read, and the numbers agree across languages. With --apply
the texts are merged into scripts/i18n/new_animals/<lang>.json and the
animals are appended to lib/repositories/animal_repository.dart in the order
of docs/animal-art/animals.json (animals already listed are left alone, so
saved ids never move). Afterwards run add_animals.py with the printed names.
"""
import itertools
import json
import pathlib
import re
import sys
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "scripts" / "i18n" / "new_animals"
REPO = ROOT / "lib" / "repositories" / "animal_repository.dart"
LANGS = ["en-US", "tr-TR", "ru-RU", "pt-BR", "hi-IN", "es-ES", "ar-SA", "de-DE"]
SUFFIXES = ["", "_desc", "_size", "_weight", "_lifespan", "_habitat", "_diet",
            "_fun_fact_1", "_fun_fact_2", "_fun_fact_3"]
TRAITS = {
    "group": ["farm", "wild", "birds", "water", "small"],
    "home": ["farm", "house", "savanna", "forest", "jungle", "sea", "ice", "desert", "lake",
             "mountain", "meadow", "city"],
    "food": ["grass", "plants", "meat", "fish", "insects", "seeds", "fruit", "nectar", "everything"],
    "size": ["smaller", "same", "bigger"],
}
# The same patterns as lib/utils/animal_data_parser.dart. They match the
# beginning of the word right after a number; "$" marks an abbreviation that
# is the whole word.
WEIGHT = re.compile(
    r"t$|ton|т$|тонн|टन|طن|أطنان"
    r"|kg|kilo|кг|кило|किलो|किग्रा|كغ|كجم|كيلو"
    r"|g$|gr$|gram|г$|гр$|грамм|ग्राम|غرام|جرام")
LENGTH = re.compile(
    r"cm|centi|centí|zenti|santi|см|санти|सेमी|सेंटी|سم|سنتي"
    r"|m$|met|м$|метр|मीटर|متر|أمتار")
LIFESPAN = re.compile(
    r"year|yıl|jahr|año|ano|год|лет|साल|वर्ष|سن|عام|أعوام"
    r"|month|ay|monat|mes|mês|месяц|महीन|माह|شهر|أشهر|شهور"
    r"|week|hafta|woche|seman|недел|हफ़्त|हफ्त|सप्ताह|أسبوع|أسابيع"
    r"|day|gün|tag|día|dia|день|дня|дней|दिन|يوم|أيام")
SPACE = "[ \u00a0\u202f]"
# Thousands may be marked with a comma, a point or a space, also the Indian
# way ("1,40,000"). A number starting with 0 is always a decimal.
GROUPED = rf"[1-9]\d{{0,2}}(?:(?:[.,]|{SPACE})\d{{3}})+(?!\d)|[1-9]\d?(?:,\d{{2}})+,\d{{3}}(?!\d)"
NUMBER = re.compile(rf"{GROUPED}|\d+(?:[.,]\d+)?")


def numbers(text: str) -> list:
    return [re.sub(r"\D", "", n) if re.fullmatch(GROUPED, n) else n.replace(",", ".")
            for n in NUMBER.findall(text)]


def has_unit(text: str, units: re.Pattern) -> bool:
    """Whether the word right after one of the numbers is one of the units."""
    text = text.lower()
    for number in NUMBER.finditer(text):
        rest = re.sub(rf"^{SPACE}*", "", text[number.end():])
        word = "".join(itertools.takewhile(
            lambda c: unicodedata.category(c)[0] in "LM", rest))
        if units.match(word):
            return True
    return False


def main() -> int:
    apply = "--apply" in sys.argv
    traits, texts, problems = {}, {lang: {} for lang in LANGS}, []
    for path in sorted((SRC / "batches").glob("batch_*.json")):
        batch = json.loads(path.read_text(encoding="utf-8"))
        traits.update(batch["traits"])
        for lang in LANGS:
            texts[lang].update(batch["texts"].get(lang, {}))

    library = json.loads((ROOT / "docs" / "animal-art" / "animals.json").read_text(encoding="utf-8"))
    wanted = [a for a in library if a["qc_status"] == "ok"]
    listed = re.findall(r"^\s*\('([a-z_]+)',\s*AnimalGroup", REPO.read_text(encoding="utf-8"), flags=re.M)
    new = [a["id"] for a in wanted if a["id"] not in listed]

    for animal in new:
        if animal not in traits:
            problems.append(f"{animal}: no traits")
            continue
        for kind, allowed in TRAITS.items():
            if traits[animal].get(kind) not in allowed:
                problems.append(f"{animal}: {kind} = {traits[animal].get(kind)!r}")
        for lang in LANGS:
            for suffix in SUFFIXES:
                value = texts[lang].get(animal + suffix)
                if not isinstance(value, str) or not value.strip() or "\n" in value:
                    problems.append(f"{animal}{suffix} [{lang}]: missing, empty or multi-line")
            size, weight = texts[lang].get(animal + "_size", ""), texts[lang].get(animal + "_weight", "")
            if not has_unit(size, LENGTH):
                problems.append(f"{animal}_size [{lang}]: no readable unit in {size!r}")
            if not has_unit(weight, WEIGHT):
                problems.append(f"{animal}_weight [{lang}]: no readable unit in {weight!r}")
            lifespan = texts[lang].get(animal + "_lifespan", "")
            if not has_unit(lifespan, LIFESPAN):
                problems.append(f"{animal}_lifespan [{lang}]: no readable unit in {lifespan!r}")
            if re.search(r"[٠-٩०-९]", size + weight + lifespan):
                problems.append(f"{animal} [{lang}]: non-Western digits")
        for suffix in ("_size", "_weight", "_lifespan"):
            seen = {lang: numbers(texts[lang].get(animal + suffix, "")) for lang in LANGS}
            if not seen["en-US"] or len({tuple(v) for v in seen.values()}) != 1:
                problems.append(f"{animal}{suffix}: numbers differ across languages {seen}")
        tr = next(a["name_tr"] for a in wanted if a["id"] == animal)
        if texts["tr-TR"].get(animal) != tr:
            problems.append(f"{animal}: Turkish name {texts['tr-TR'].get(animal)!r}, expected {tr!r}")

    for problem in problems:
        print("PROBLEM:", problem.encode("ascii", "backslashreplace").decode())
    print(f"{len(new)} new animals, {len(problems)} problems")
    if problems or not apply:
        return 1 if problems else 0

    for lang in LANGS:
        path = SRC / f"{lang}.json"
        current = json.loads(path.read_text(encoding="utf-8"))
        current.update({animal + s: texts[lang][animal + s] for animal in new for s in SUFFIXES})
        path.write_text(json.dumps(current, ensure_ascii=False, indent=1) + "\n",
                        encoding="utf-8", newline="\n")
    lines = ["    // Added with the 3D picture set; their sounds are added later."]
    for animal in new:
        t = traits[animal]
        lines.append(f"    ('{animal}', AnimalGroup.{t['group']}, AnimalHome.{t['home']}, "
                     f"AnimalFood.{t['food']}, AnimalSize.{t['size']}),")
    repo = REPO.read_text(encoding="utf-8")
    marker = "  ]);\n"
    at = repo.index(marker)
    REPO.write_text(repo[:at] + "\n".join(lines) + "\n" + repo[at:], encoding="utf-8", newline="\n")
    print("added:", " ".join(new))
    return 0


if __name__ == "__main__":
    sys.exit(main())
