"""Cuts the drawings Gemini made on flat magenta into transparent pictures.

Usage (from the project root):
    python scripts/art/cutouts.py                      # every sheet
    python scripts/art/cutouts.py snow_wave sheet.jpeg   # take in a new sheet

The sheets are kept in art/lands and art/props as <sheet>.webp, at full size
and quality 95. The app ships one picture for each drawing on them:
assets/lands (the homes on the planet) and assets/props (what an animal hides
behind).
"""
import pathlib
import sys

from PIL import Image, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]

# Folder, columns, rows and the drawings of a sheet; None is not used.
SHEETS = {
    "near": ("lands", 3, 2, ["house", "farm", "city", "meadow", "lake", "forest"]),
    "far": ("lands", 3, 2, ["jungle", "savanna", "desert", "sea", "mountain", "ice"]),
    "bush_grass": ("props", 2, 1, [None, "grass"]),
    "green": ("props", 2, 2, ["bush", "ferns", "reeds", "coral"]),
    "stone": ("props", 2, 2, [None, "boulders", "desert_rocks", None]),
    "snow_wave": ("props", 2, 1, ["snow", "wave"]),
}

# Thin dry blades keep some magenta between them. These drawings have no pink
# of their own, so their red and blue are held to a share of the green.
GOLDEN = {"grass": (1.45, 0.55), "savanna": (1.75, 0.72)}

# The longer side; a hiding place is at most half a screen wide.
SIZE = {"lands": 720, "props": 560}


def without_magenta(sheet: Image.Image) -> Image.Image:
    """Alpha from the distance to magenta, and its light taken off the edges."""
    red, green, blue = sheet.convert("RGB").split()
    # Magenta is high in red and blue and empty in green.
    pink = ImageChops.subtract(ImageChops.darker(red, blue), green)
    alpha = pink.point(lambda v: 255 if v < 40 else 0 if v > 150 else round(255 * (150 - v) / 110))
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    # What is still pinker than a natural colour near an edge is pulled down.
    spill = pink.point(lambda v: max(0, v - 12))
    edge = alpha.filter(ImageFilter.MinFilter(9)).point(lambda v: 255 if v < 250 else 0)
    spill = ImageChops.multiply(spill, edge)
    return Image.merge(
        "RGBA", (ImageChops.subtract(red, spill), green, ImageChops.subtract(blue, spill), alpha)
    )


def golden(picture: Image.Image, most_red: float, most_blue: float) -> Image.Image:
    red, green, blue, alpha = picture.split()
    red = ImageChops.darker(red, green.point(lambda v: min(255, round(v * most_red))))
    blue = ImageChops.darker(blue, green.point(lambda v: round(v * most_blue)))
    return Image.merge("RGBA", (red, green, blue, alpha))


def cut(sheet: pathlib.Path) -> None:
    folder, columns, rows, names = SHEETS[sheet.stem]
    whole = without_magenta(Image.open(sheet))
    width, height = whole.size
    shipped = ROOT / "assets" / folder
    shipped.mkdir(parents=True, exist_ok=True)
    for place, name in enumerate(names):
        if name is None:
            continue
        row, column = divmod(place, columns)
        cell = whole.crop((
            width * column // columns,
            height * row // rows,
            width * (column + 1) // columns,
            height * (row + 1) // rows,
        ))
        solid = cell.getchannel("A").point(lambda v: 255 if v > 60 else 0)
        picture = cell.crop(solid.getbbox())
        if name in GOLDEN:
            picture = golden(picture, *GOLDEN[name])
        picture.thumbnail((SIZE[folder], SIZE[folder]), Image.LANCZOS)
        out = shipped / f"{name}.webp"
        picture.save(out, "WEBP", quality=88, method=6)
        print(f"{folder}/{name}: {picture.size}, {out.stat().st_size / 1024:.0f} KB")


def take_in(name: str, drawing: str) -> pathlib.Path:
    sheet = ROOT / "art" / SHEETS[name][0] / f"{name}.webp"
    sheet.parent.mkdir(parents=True, exist_ok=True)
    Image.open(drawing).convert("RGB").save(sheet, "WEBP", quality=95, method=6)
    return sheet


if __name__ == "__main__":
    if len(sys.argv) == 3:
        cut(take_in(sys.argv[1], sys.argv[2]))
    else:
        for name, (folder, *_) in SHEETS.items():
            cut(ROOT / "art" / folder / f"{name}.webp")
