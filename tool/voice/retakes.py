"""Reads names again that came out flat or were not understood.

retakes.py <language> write <reading> <lead> <id ...>
    Writes take-<reading>.json and .txt: before each name stands the [lead], a
    short question that the name answers, so that it is called and not listed.
retakes.py <language> mix <reading> <id ...>
    The same without a lead, in the order given. With whole sentences between
    them, names keep the tone of the long readings.
retakes.py <language> choose
    Cuts the readings that are there, listens to every take and to the clip in
    use, and keeps the best of them. What was replaced goes to clips-old.

The words come first: only the takes Whisper understands best are left. Among
those the one is best whose tone moves most without standing out among the other
names, see timbre.py. That is a measure, not an ear: what a person has chosen
stands as "picked" in takes.json and is left alone.
"""
import json
import shutil
import sys

import numpy as np

import lines as script
from audio import RATE, RAW, Ears, envelope, letters, load, save
from check import alike, in_words
from cut import called, cuts_of, levelled, trimmed
from melody import tone
import timbre


def write(language, reading, lead, wanted):
    line = {x[0]: x[2] for x in script.lines(language)}
    ids, said = [], []
    for name in wanted:
        ids += ['lead', name, name]
        said += [lead, line[name], line[name]]
    folder = RAW / language
    (folder / f'take-{reading}.json').write_text(json.dumps(ids), encoding='utf-8')
    (folder / f'take-{reading}.txt').write_text('\n\n'.join(said), encoding='utf-8', newline='\n')
    print(len(wanted), 'names', len('\n\n'.join(said)), 'letters')


def mix(language, reading, wanted):
    line = {x[0]: x[2] for x in script.lines(language)}
    folder = RAW / language
    text = '\n\n'.join(line[name] for name in wanted)
    (folder / f'take-{reading}.json').write_text(json.dumps(wanted), encoding='utf-8')
    (folder / f'take-{reading}.txt').write_text(text, encoding='utf-8', newline='\n')
    print(len(wanted), 'lines', len(text), 'letters')


def choose(language):
    folder = RAW / language
    line = {x[0]: x for x in script.lines(language)}
    ears = Ears()
    takes = {}
    for file in sorted(folder.glob('take-*.json')):
        reading = file.with_suffix('.mp3')
        if not reading.exists():
            continue
        ids = json.loads(file.read_text(encoding='utf-8'))
        said = file.with_suffix('.txt').read_text(encoding='utf-8').split('\n\n')
        sound = load(reading)
        loud = np.percentile(envelope(sound), 95)
        cuts, _ = cuts_of(sound, said, ears.words(reading, language))
        for k, name in enumerate(ids):
            if name != 'lead':
                clip = trimmed(sound[int(cuts[k] * RATE):int(cuts[k + 1] * RATE)], loud)
                clip = levelled(called(clip) if line[name][4] == 'name' else clip)
                where = folder / f'takes/{name}-{file.stem[5:]}-{k}.wav'
                save(clip, where)
                takes.setdefault(name, []).append(where)
    kept = folder / 'takes.json'
    before = json.loads(kept.read_text(encoding='utf-8')) if kept.exists() else {}
    chosen = {name: take for name, take in before.items() if take.get('picked')}
    takes = {name: files for name, files in takes.items() if name not in chosen}
    standing, limit = timbre.usual(language, set(takes))
    rest = np.zeros(8000, '<f4')
    for name, files in takes.items():
        used, old = folder / f'clips/{name}.wav', folder / f'clips-old/{name}.wav'
        first = old if old.exists() else used
        files = [first, *files] if first.exists() else files
        sounds = [load(f, 16000) for f in files]
        heard = ears.texts([np.concatenate([rest, x, rest]) for x in sounds], language)
        said = line[name][2]
        best, rows = None, []
        clearest = max(alike(in_words(language, h), said) for h in heard)
        for file, x, h in zip(files, sounds, heard):
            found = alike(in_words(language, h), said)
            is_name = line[name][4] == 'name'
            high, wide, _ = tone(x) if is_name else (0, 6, 0)
            out = standing(x, said) if is_name else 0
            took, size = len(x) / 16000, len(letters(said))
            score = (4 * min(found, .95) + min(wide, 7) / 10 - max(0, out - limit * .8) / 2
                     - 2 * max(0, took - (.55 + size * .1)) - 2 * max(0, .4 - took))
            rows.append((round(score, 2), file.stem, round(found, 2), h, high, wide,
                         round(out, 2), round(took, 2)))
            if found > clearest - .02 and (best is None or score > best[0] + .1):
                best = (score, file, found)
        if best[1] != first and used.exists() and not old.exists():
            old.parent.mkdir(exist_ok=True)
            shutil.copyfile(used, old)
        if best[1] != used:
            shutil.copyfile(best[1], used)
        chosen[name] = {'file': best[1].stem, 'rows': rows}
        print(f"{'?' if best[2] < .75 else ' '} {name} {said} <- {best[1].stem}")
        for row in rows:
            print('      ', *row)
    kept.write_text(json.dumps(chosen, ensure_ascii=False, indent=1), encoding='utf-8')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    if sys.argv[2] == 'write':
        write(sys.argv[1], sys.argv[3], sys.argv[4], sys.argv[5:])
    elif sys.argv[2] == 'mix':
        mix(sys.argv[1], sys.argv[3], sys.argv[4:])
    else:
        choose(sys.argv[1])
