"""Puts the lines of a language into a few long readings: batches.py <language>

A name read among a hundred other names sounds like a list. So every animal is
called and then tells its three facts; the short lines of the quiz and of the
information page stand between the animals. Two blank lines apart, the voice
rests between them, and that is where the reading is cut.

Writes <raw>/<language>/batch-<n>.json and .txt. The raw readings stay out of
the repository.
"""
import json
import pathlib
import sys

import lines as script

RAW = pathlib.Path('C:/projects/_releases/animal_sounds/ses-ham')
SIZE = 2800
# What the owner heard and chose stands in the first batch, to compare with.
FIRST = {'tr': ['hippopotamus', 'emu', 'dog', 'lion', 'opossum']}


def blocks(language):
    every = script.lines(language)
    animals, between = {}, []
    for line in every:
        name = line[0].split('_fun_fact_')[0]
        if line[4] == 'fact' or (line[4] == 'name' and not line[0].startswith('animal_names')):
            animals.setdefault(name, []).append(line)
        else:
            between.append(line)
    first = FIRST.get(language, [])
    order = first + [name for name in animals if name not in first]
    # The other lines, spread evenly between the animals.
    for i, name in enumerate(order):
        yield animals[name]
        a, b = (len(between) * k // len(order) for k in (i, i + 1))
        for line in between[a:b]:
            yield [line]


def main(language):
    out = RAW / language
    out.mkdir(parents=True, exist_ok=True)
    batches, now = [], []
    for block in blocks(language):
        if sum(len(x[2]) + 2 for x in now) + sum(len(x[2]) + 2 for x in block) > SIZE:
            batches.append(now)
            now = []
        now = now + block
    batches.append(now)
    for n, batch in enumerate(batches, 1):
        text = '\n\n'.join(x[2] for x in batch)
        (out / f'batch-{n:02}.json').write_text(
            json.dumps([x[0] for x in batch]), encoding='utf-8')
        (out / f'batch-{n:02}.txt').write_text(text, encoding='utf-8', newline='\n')
        print(n, len(batch), 'lines', len(text), 'letters')


if __name__ == '__main__':
    main(sys.argv[1])
