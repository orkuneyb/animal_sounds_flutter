"""Draws many sounds on one sheet: spectrogram strips with length and loudness.

Usage (from the project root):
    python scripts/sounds/sheet.py out.png file1.mp3 file2.mp3 ...
    python scripts/sounds/sheet.py out.png --top 6000 file1.mp3 ...   0-6 kHz instead of 0-12 kHz

Only reads the files. The strips are for finding clipped, silent, noisy or
clearly wrong sounds by eye, before and beside measure_accuracy.py.
"""
import concurrent.futures
import pathlib
import re
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw

WIDTH, HEIGHT, COLUMNS = 460, 130, 4


def strip(job: tuple) -> tuple:
    path, top, folder = job
    image = pathlib.Path(folder) / (re.sub(r"\W+", "_", str(path)) + ".png")
    run = subprocess.run(
        ["ffmpeg", "-hide_banner", "-y", "-i", str(path), "-filter_complex",
         f"[0:a]aformat=channel_layouts=mono,asplit[a][b];[a]aresample={2 * top},showspectrumpic=s={WIDTH}x{HEIGHT}:"
         f"legend=0:scale=log[p];[b]ebur128=peak=true[c]", "-map", "[p]", "-frames:v", "1", str(image), "-map", "[c]", "-f", "null", "-"],
        capture_output=True, text=True, encoding="utf-8", errors="replace")
    length = re.search(r"Duration: 00:00:([\d.]+)", run.stderr)
    tail = run.stderr[run.stderr.rfind("Summary:"):]
    loud, peak = re.search(r"I:\s+(-?[\d.]+)", tail), re.search(r"Peak:\s+(-?[\d.]+)", tail)
    text = f"{path.parent.name}/{path.stem}  {length.group(1) if length else '?'}s " \
           f"{loud.group(1) if loud else '?'} LUFS pk {peak.group(1) if peak else '?'}"
    return image, text


def main() -> int:
    args = sys.argv[2:]
    top = 12000
    if "--top" in args:
        at = args.index("--top")
        top = int(args[at + 1])
        del args[at:at + 2]
    files = [pathlib.Path(a) for a in args]
    rows = (len(files) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGB", (COLUMNS * (WIDTH + 8), rows * (HEIGHT + 20)), "white")
    draw = ImageDraw.Draw(sheet)
    with tempfile.TemporaryDirectory() as folder, concurrent.futures.ThreadPoolExecutor(6) as pool:
        for n, (image, text) in enumerate(pool.map(strip, [(f, top, folder) for f in files])):
            x, y = (n % COLUMNS) * (WIDTH + 8), (n // COLUMNS) * (HEIGHT + 20)
            draw.text((x + 3, y + 3), text, fill="black")
            if image.exists():
                sheet.paste(Image.open(image).convert("RGB"), (x, y + 17))
    sheet.save(sys.argv[1])
    return 0


if __name__ == "__main__":
    sys.exit(main())
