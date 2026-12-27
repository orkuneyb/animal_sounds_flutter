"""Puts the clips of a language into the app: export.py <language>

<assets of Android>/voice#lang_<language>/<id>.ogg Opus, one channel, 24 kbit/s
<assets of Android>/voice#lang_<language>/index.json the text on the screen -> <id>
tool/voice/recorded/<language>.json where each recording comes from
"""
import concurrent.futures as pool
import json
import shutil
import sys

import lines as script
from audio import RATE, RAW, encode, load

BITRATE = '24k'


def main(language):
    raw = RAW / language
    out = script.ROOT / f'android/app/src/main/assets/voice#lang_{language}'
    source = json.loads((raw / 'sources.json').read_text(encoding='utf-8'))
    batch_of = {}
    for file in sorted(raw.glob('batch-*.json')):
        for name in json.loads(file.read_text(encoding='utf-8')):
            batch_of[name] = file.stem.split('-', 1)[1]
    takes = raw / 'takes.json'
    if takes.exists():
        for name, take in json.loads(takes.read_text(encoding='utf-8')).items():
            if take['file'] != name:
                batch_of[name] = 'take-' + take['file'].rsplit('-', 2)[1]
    every = script.lines(language)
    missing = [x[0] for x in every if not (raw / f'clips/{x[0]}.wav').exists()]
    if missing:
        sys.exit(f'no clip for {missing}')
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)

    def one(line):
        name = line[0].replace('+', '-')
        clip = load(raw / f'clips/{line[0]}.wav')
        encode(clip, out / f'{name}.ogg', '-c:a', 'libopus', '-b:a', BITRATE, '-vbr', 'on',
               '-application', 'audio', '-compression_level', '10', '-map_metadata', '-1',
               '-fflags', '+bitexact', '-flags:a', '+bitexact')
        return name, len(clip) / RATE

    with pool.ThreadPoolExecutor(8) as workers:
        made = list(workers.map(one, every))
    index = {line[1]: name for line, (name, _) in zip(every, made)}
    (out / 'index.json').write_text(
        json.dumps(index, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    recorded = {
        'made with': 'OpenSpeaker, text to speech; no person was recorded',
        'voice': source['voice'],
        'readings': {n: {'task': t.split('_')[0], 'credits': c} for n, (t, c) in source['tasks'].items()},
        'clips': {
            name: {'keys': line[3], 'said': line[2], 'reading': batch_of.get(line[0]),
                   'seconds': round(seconds, 2)}
            for line, (name, seconds) in zip(every, made)
        },
    }
    file = script.ROOT / f'tool/voice/recorded/{language}.json'
    file.parent.mkdir(exist_ok=True)
    file.write_text(json.dumps(recorded, ensure_ascii=False, indent=1) + '\n',
                    encoding='utf-8', newline='\n')
    size = sum(f.stat().st_size for f in out.iterdir())
    print(language, len(made), 'recordings', round(sum(s for _, s in made)), 'seconds',
          round(size / 1e6, 2), 'MB')


if __name__ == '__main__':
    main(sys.argv[1])
