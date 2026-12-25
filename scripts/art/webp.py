"""Makes the pictures the app ships from the original drawings.

Usage (from the project root):
    python scripts/art/webp.py            # every animal
    python scripts/art/webp.py lion owl   # only these

Reads art/animal_images/<name>.png and writes assets/animal_images/<name>.webp
at the same size: colours at quality 90, the see-through edge without any loss.
Every new file is opened again and its edge compared with the drawing; if one
differs, the script ends with an error. Without names it also removes shipped
pictures that no longer have a drawing.
"""
import pathlib
import sys

from PIL import Image, ImageChops

ROOT = pathlib.Path(__file__).resolve().parents[2]
DRAWINGS = ROOT / "art" / "animal_images"
SHIPPED = ROOT / "assets" / "animal_images"
QUALITY = 90


def convert(drawing: pathlib.Path) -> tuple[int, int]:
    """Writes one picture; returns the sizes of the drawing and the picture."""
    picture = SHIPPED / f"{drawing.stem}.webp"
    original = Image.open(drawing).convert("RGBA")
    original.save(picture, "WEBP", quality=QUALITY, alpha_quality=100, method=6)
    made = Image.open(picture).convert("RGBA")
    if ImageChops.difference(original.getchannel("A"), made.getchannel("A")).getbbox():
        raise SystemExit(f"{picture.name}: the edge changed")
    return drawing.stat().st_size, picture.stat().st_size


def main(names: list[str]) -> int:
    drawings = [DRAWINGS / f"{name}.png" for name in names] or sorted(DRAWINGS.glob("*.png"))
    missing = [d.name for d in drawings if not d.exists()]
    if missing or not drawings:
        raise SystemExit(f"no drawing: {', '.join(missing) or DRAWINGS}")
    SHIPPED.mkdir(parents=True, exist_ok=True)
    sizes = [convert(d) for d in drawings]
    if not names:
        for picture in SHIPPED.iterdir():
            if not (DRAWINGS / f"{picture.stem}.png").exists() or picture.suffix != ".webp":
                print("removed", picture.name)
                picture.unlink()
    before, after = (sum(column) / 1e6 for column in zip(*sizes))
    print(f"{len(sizes)} pictures, {before:.2f} MB of drawings, {after:.2f} MB shipped")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
