"""Builds Play Store listing images from the raw captures, in every app language.

Usage (from the project root, after capture_test.dart has run for a locale):
    python scripts/store_assets/compose.py            all locales with captures
    python scripts/store_assets/compose.py tr-TR      just these
    python scripts/store_assets/compose.py --shot 2   just this picture, in every locale
    python scripts/store_assets/compose.py --feature  just the feature graphic, in every locale

Reads  build/store_assets/raw/<locale>/*.png, raw-tablet and scripts/store_assets/copy.json
Writes build/store_assets/out/<locale>/phone_NN.png          (1080x1920)
       build/store_assets/out/<locale>/tablet_NN.png         (1440x2560)
       build/store_assets/out/<locale>/feature_graphic.png   (1024x500)
       build/store_assets/out/<locale>/onizleme.jpg          (all of them on one sheet)

They move to docs/store-assets once the owner has said yes to them.

The pages are laid out as HTML and photographed with Chrome or Edge. Hindi
and Arabic have no letters in the app font, so the pages name Windows fonts
that do as a fallback; Arabic pages run right to left.
"""
import json
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
RAW = ROOT / "build" / "store_assets" / "raw"
RAW_TABLET = ROOT / "build" / "store_assets" / "raw-tablet"
OUT = ROOT / "build" / "store_assets" / "out"
TMP = ROOT / "build" / "store_assets" / "html"
FONTS = ROOT / "assets" / "google_fonts"
IMAGES = ROOT / "art" / "animal_images"
SCENES = ROOT / "art" / "scenes"
COPY = json.loads((pathlib.Path(__file__).with_name("copy.json")).read_text(encoding="utf-8"))
FAMILY = "'Nunito','Nirmala UI','Dubai','Segoe UI',sans-serif"

CHROME_CANDIDATES = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
]

# (raw capture, landscape behind it, tint of its upper part, stickers left and right)
SHOTS = [
    ("01_map", "savanna", "#C2581B", ["red_panda", "flamingo"]),
    ("02_stage", "desert", "#B4431F", ["snow_leopard", "toucan"]),
    ("03_home", "farm", "#3F7A1E", ["hedgehog", "chicken"]),
    ("04_album", "forest", "#1F6B47", ["koala", "chameleon"]),
    ("05_guess", "lake", "#1C6F9E", ["frog", "chimpanzee"]),
    ("06_today", "meadow", "#4E7F1B", ["butterfly", "rabbit"]),
    ("07_info", "mountain", "#3F63A6", ["polar_bear", "eagle"]),
    ("08_games", "jungle", "#17684A", ["lemur", "tiger"]),
]
# These keep their buttons at the bottom, so the whole phone is shown.
WHOLE = {"01_map", "02_stage"}
# Here the second line explains the first one and is written smaller.
EXPLAINED = {"07_info", "08_games"}
EXPLAINED_IN = {("tr-TR", "06_today"), ("de-DE", "06_today")}
# Feature graphic: (animal, left, top, height), back row first.
PARADE = [("giraffe", 782, 24, 340), ("elephant", 560, 118, 246), ("flamingo", 452, 160, 220),
          ("zebra", 700, 168, 240), ("lion", 628, 232, 240), ("red_panda", 504, 304, 170),
          ("meerkat", 852, 284, 184)]


def uri(path: pathlib.Path) -> str:
    return path.resolve().as_uri()


def font_css() -> str:
    faces = []
    for weight, name in [(600, "SemiBold"), (700, "Bold"), (800, "ExtraBold"), (900, "Black")]:
        faces.append(
            "@font-face{font-family:'Nunito';font-weight:%d;src:url('%s');}"
            % (weight, uri(FONTS / f"Nunito-{name}.ttf"))
        )
    return "".join(faces)


def direction(locale: str) -> str:
    return "rtl" if locale.startswith("ar") else "ltr"


def outline(width: int) -> str:
    """The white edge of a sticker, as the album of the app has it."""
    around = [(1, 0), (-1, 0), (0, 1), (0, -1), (.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7)]
    return " ".join(f"drop-shadow({x * width:.1f}px {y * width:.1f}px 0 #fff)" for x, y in around)


def phone_html(locale: str, raw: pathlib.Path, scene: str, tint: str, stickers: list,
               line1: str, line2: str, tablet: bool = False, small: bool = False,
               whole: bool = False) -> str:
    """One picture of 1080x1920; that of a tablet is drawn larger by its scale."""
    longest = len(line1) if small else max(len(line1), len(line2))
    size = 92 if longest > 15 else 106 if longest > 12 else 128
    width, edge, corner = (850, 26, 58) if tablet else (650, 18, 78) if whole else (820, 22, 92)
    return f"""<!doctype html><html dir="{direction(locale)}"><head><meta charset="utf-8"><style>
{font_css()}
*{{margin:0;padding:0;box-sizing:border-box}}
html,body{{width:1080px;height:1920px;overflow:hidden}}
body{{font-family:{FAMILY};position:relative;background:{tint}}}
.scene{{position:absolute;inset:-60px;background:url('{uri(SCENES / (scene + ".webp"))}') center/cover;
  filter:blur(9px) saturate(1.1)}}
.shade{{position:absolute;inset:0;background:linear-gradient(180deg,{tint} 0%,{tint}E6 17%,{tint}00 46%)}}
.head{{position:absolute;left:30px;right:30px;top:0;height:470px;display:flex;flex-direction:column;
  align-items:center;justify-content:center;text-align:center;color:#fff;text-shadow:0 6px 0 rgba(0,0,0,.2)}}
.l1{{font-weight:900;font-size:{size}px;line-height:1.08;letter-spacing:-2px;white-space:nowrap}}
.l2.small{{font-weight:800;font-size:62px;letter-spacing:0;line-height:1.2;color:#FFF3D6;margin-top:8px}}
.phone{{position:absolute;left:50%;top:484px;width:{width}px;margin-left:-{width // 2}px;
  padding:{edge}px;border-radius:{corner}px;background:#1c1b22;
  box-shadow:0 40px 90px rgba(0,0,0,.4),inset 0 0 0 3px #3a3944}}
.phone img{{display:block;width:{width - 2 * edge}px;border-radius:{corner - edge}px}}
.sticker{{position:absolute;width:250px;height:270px;object-fit:contain;
  filter:{outline(7)} drop-shadow(0 14px 16px rgba(0,0,0,.35))}}
.s1{{left:{4 if whole else -28}px;top:{1560 if tablet else 1010}px;transform:rotate(-8deg)}}
.s2{{right:{4 if whole else -28}px;top:{1230 if tablet else 1500}px;transform:rotate(7deg)}}
</style></head><body>
<div class="scene"></div><div class="shade"></div>
<div class="head"><div class="l1">{line1}</div><div class="l1 {'l2 small' if small else ''}">{line2}</div></div>
<div class="phone"><img src="{uri(raw)}"></div>
<img class="sticker s1" src="{uri(IMAGES / (stickers[0] + '.png'))}">
<img class="sticker s2" src="{uri(IMAGES / (stickers[1] + '.png'))}">
</body></html>"""


def feature_html(locale: str, copy: dict) -> str:
    animals = "".join(
        f'<img class="a" style="left:{left}px;top:{top}px;height:{height}px" src="{uri(IMAGES / (name + ".png"))}">'
        for name, left, top, height in PARADE)
    longest = max(len(word) for word in copy["title"].split())
    size = 60 if longest > 9 else 80 if len(copy["title"]) <= 14 else 66
    return f"""<!doctype html><html dir="{direction(locale)}"><head><meta charset="utf-8"><style>
{font_css()}
*{{margin:0;padding:0;box-sizing:border-box}}
html,body{{width:1024px;height:500px;overflow:hidden}}
body{{font-family:{FAMILY};position:relative;background:url('{uri(SCENES / "savanna.webp")}') center 70%/cover}}
.shade{{position:absolute;inset:0;background:linear-gradient(90deg,#8A3A0BE0 0%,#8A3A0BB0 34%,#8A3A0B00 62%)}}
.txt{{position:absolute;left:48px;top:0;bottom:0;width:{400 if direction(locale) == 'rtl' else 470}px;display:flex;flex-direction:column;
  justify-content:center;align-items:flex-start;color:#fff;direction:{direction(locale)}}}
.title{{font-weight:900;font-size:{size}px;line-height:1.05;letter-spacing:-1.5px;text-shadow:0 5px 0 rgba(0,0,0,.25)}}
.tag{{font-weight:800;font-size:27px;margin-top:20px;color:#5A2A0C;background:#FFF6DF;padding:9px 24px;
  border-radius:999px;box-shadow:0 6px 0 rgba(0,0,0,.18);white-space:nowrap}}
.badge{{font-weight:900;font-size:28px;margin-top:16px;color:#fff;background:#E5701A;padding:8px 24px;
  border-radius:999px;box-shadow:0 6px 0 rgba(0,0,0,.18);white-space:nowrap}}
.a{{position:absolute;filter:drop-shadow(0 12px 9px rgba(60,28,6,.4))}}
</style></head><body><div class="shade"></div>
{animals}
<div class="txt"><div class="title">{copy['title']}</div><div class="tag">{copy['tagline']}</div>
<div class="badge">{copy['badge']}</div></div>
</body></html>"""


def render(chrome: str, html: str, name: str, out: pathlib.Path, w: int, h: int, scale: float = 1) -> None:
    TMP.mkdir(parents=True, exist_ok=True)
    out.parent.mkdir(parents=True, exist_ok=True)
    page = TMP / f"{name}.html"
    page.write_text(html, encoding="utf-8")
    subprocess.run(
        [chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         f"--force-device-scale-factor={scale:.6f}", f"--window-size={w},{h}",
         "--virtual-time-budget=4000", f"--screenshot={out}", uri(page)],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    # Play rejects PNGs with an alpha channel on the feature graphic.
    from PIL import Image
    Image.open(out).convert("RGB").save(out, optimize=True)
    print("wrote", out.relative_to(ROOT))


def overview(locale: str) -> None:
    """All pictures of a language on one sheet, for a quick look."""
    from PIL import Image
    folder = OUT / locale
    sheet = Image.new("RGB", (8 * 310 + 10, 2 * 543 + 360), "#15151a")
    for row, kind in enumerate(["phone", "tablet"]):
        for i in range(8):
            file = folder / f"{kind}_{i + 1:02d}.png"
            if file.exists():
                shot = Image.open(file).resize((300, 533), Image.LANCZOS)
                sheet.paste(shot, (10 + i * 310, 10 + row * 543))
    feature = Image.open(folder / "feature_graphic.png").resize((696, 340), Image.LANCZOS)
    sheet.paste(feature, (10, 2 * 543 + 10))
    sheet.save(folder / "onizleme.jpg", quality=88)


def main() -> int:
    chrome = next((c for c in CHROME_CANDIDATES if pathlib.Path(c).exists()), None)
    if chrome is None:
        print("Chrome or Edge not found", file=sys.stderr)
        return 1
    args = sys.argv[1:]
    feature_only = "--feature" in args
    if feature_only:
        args.remove("--feature")
    only = None
    if "--shot" in args:
        at = args.index("--shot")
        only = int(args[at + 1])
        del args[at:at + 2]
    wanted = args or list(COPY)
    for locale in wanted:
        copy, raw_dir = COPY[locale], RAW / locale
        if not raw_dir.exists():
            print("skip", locale, "(no captures)")
            continue
        for i, (shot, lines) in enumerate(zip(SHOTS, copy["shots"]), start=1):
            if feature_only or only not in (None, i):
                continue
            name, scene, tint, stickers = shot
            for kind, folder, scale in (("phone", raw_dir, 1), ("tablet", RAW_TABLET / locale, 4 / 3)):
                raw = folder / f"{name}.png"
                if not raw.exists():
                    print("skip", kind, name, "(no capture)")
                    continue
                html = phone_html(locale, raw, scene, tint, stickers, *lines, tablet=kind == "tablet",
                                  small=name in EXPLAINED or (locale, name) in EXPLAINED_IN,
                                  whole=name in WHOLE)
                render(chrome, html, f"{locale}_{kind}_{i:02d}",
                       OUT / locale / f"{kind}_{i:02d}.png", 1080, 1920, scale)
        if only is None:
            render(chrome, feature_html(locale, copy),
                   f"{locale}_feature", OUT / locale / "feature_graphic.png", 1024, 500)
        overview(locale)
    return 0


if __name__ == "__main__":
    sys.exit(main())
