"""Puts the lines of a language into a few long readings: batches.py <language> [short]

A name read among a hundred other names sounds like a list. So every animal is
called and then tells its three facts; the short lines of the quiz and of the
information page stand between the animals. Two blank lines apart, the voice
rests between them, and that is where the reading is cut. What is in a reading
already is left out: new texts go into new readings. With short the rows below
"More" wait: they are most of the letters, and what the names and facts teach
about a voice comes first.

Writes <raw>/<language>/batch-<n>.json and .txt. The raw readings stay out of
the repository.
"""
import json
import pathlib
import re
import sys

import lines as script

RAW = pathlib.Path('C:/projects/_releases/animal_sounds/voice-raw')
SIZE = 2800
# What the owner heard and chose stands in the first batch, to compare with.
FIRST = {'tr': ['hippopotamus', 'emu', 'dog', 'lion', 'opossum']}


def blocks(language, done, short):
    every = [x for x in script.lines(language)
             if x[0] not in done and not (short and x[4] == 'detail')]
    animals, between = {}, []
    for line in every:
        name = re.sub(r'_(fun_fact_\d|' + '|'.join(script.DETAILS) + ')$', '', line[0])
        if line[4] == 'detail' or line[4] == 'fact' or (line[4] == 'name' and not line[0].startswith('animal_names')):
            animals.setdefault(name, []).append(line)
        else:
            between.append(line)
    first = [x for x in FIRST.get(language, []) if x in animals]
    order = first + [name for name in animals if name not in first]
    # The other lines, spread evenly between the animals.
    for i, name in enumerate(order):
        yield animals[name]
        a, b = (len(between) * k // len(order) for k in (i, i + 1))
        for line in between[a:b]:
            yield [line]


def main(language, short=False):
    out = RAW / language
    out.mkdir(parents=True, exist_ok=True)
    files = sorted(out.glob('batch-*.json'))
    done = {x for file in files for x in json.loads(file.read_text(encoding='utf-8'))}
    batches, now = [], []
    for block in blocks(language, done, short):
        if sum(len(x[2]) + 2 for x in now) + sum(len(x[2]) + 2 for x in block) > SIZE:
            batches.append(now)
            now = []
        now = now + block
    if batches and sum(len(x[2]) + 2 for x in now) < SIZE / 5:
        # A handful of lines on its own would be read in another tone.
        batches[-1] += now
    else:
        batches.append(now)
    for n, batch in enumerate(batches if now else [], len(files) + 1):
        text = '\n\n'.join(x[2] for x in batch)
        (out / f'batch-{n:02}.json').write_text(
            json.dumps([x[0] for x in batch]), encoding='utf-8')
        (out / f'batch-{n:02}.txt').write_text(text, encoding='utf-8', newline='\n')
        print(n, len(batch), 'lines', len(text), 'letters')


if __name__ == '__main__':
    main(sys.argv[1], 'short' in sys.argv[2:])
