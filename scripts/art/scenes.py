"""Makes the landscapes of the stage from the drawings Gemini made.

Usage (from the project root):
    python scripts/art/scenes.py                    # every scene
    python scripts/art/scenes.py forest drawing.jpeg  # take in a new drawing

The drawings are kept in art/scenes/<name>.webp at full size and quality 95.
The app ships assets/scenes/<name>.webp, 2016 x 1134: a phone that is held
upright shows only the middle third of it, and it is soft on purpose.
"""
import pathlib
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
DRAWINGS = ROOT / "art" / "scenes"
SHIPPED = ROOT / "assets" / "scenes"
SIZE = (2016, 1134)


def take_in(name: str, drawing: str) -> None:
    DRAWINGS.mkdir(parents=True, exist_ok=True)
    Image.open(drawing).convert("RGB").save(DRAWINGS / f"{name}.webp", "WEBP", quality=95, method=6)


def ship(drawing: pathlib.Path) -> None:
    picture = Image.open(drawing).convert("RGB")
    # Gemini's 16:9 is not always exact: cut the longer side, in the middle.
    width, height = picture.size
    wide = min(width, round(height * 16 / 9))
    tall = min(height, round(width * 9 / 16))
    left, top = (width - wide) // 2, (height - tall) // 2
    picture = picture.crop((left, top, left + wide, top + tall)).resize(SIZE, Image.LANCZOS)
    out = SHIPPED / f"{drawing.stem}.webp"
    picture.save(out, "WEBP", quality=86, method=6)
    print(f"{drawing.stem}: {width}x{height}, {out.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
    if len(sys.argv) == 3:
        take_in(sys.argv[1], sys.argv[2])
    SHIPPED.mkdir(parents=True, exist_ok=True)
    chosen = sys.argv[1:2]
    for path in sorted(DRAWINGS.glob("*.webp")):
        if not chosen or path.stem in chosen:
            ship(path)
