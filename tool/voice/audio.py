"""Small helpers for the recordings: reading, writing, levels, recognising."""
import os
import pathlib
import subprocess
import unicodedata
import wave

import numpy as np

RATE = 48000
RAW = pathlib.Path('C:/projects/_releases/animal_sounds/voice-raw')
os.environ.setdefault('HF_HOME', str(RAW / 'hf'))
os.environ.setdefault('HF_HUB_OFFLINE', '1')
MODEL = 'openai/whisper-large-v3-turbo'
# The rests of a reading lie 60 dB below the voice; as a share of its loud parts.
REST = .012


def load(file, rate=RATE):
    if str(file).endswith('.wav'):
        # Our own clips, hundreds of them: without a new program for each.
        with wave.open(str(file), 'rb') as clip:
            if (clip.getframerate(), clip.getnchannels(), clip.getsampwidth()) == (RATE, 1, 2):
                sound = np.frombuffer(clip.readframes(clip.getnframes()), '<i2') / 32768
                if rate != RATE:
                    from scipy.signal import resample_poly
                    sound = resample_poly(sound, rate, RATE)
                return sound.astype('<f4')
    done = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', str(file), '-ac', '1', '-ar', str(rate),
         '-f', 'f32le', '-'], capture_output=True, check=True)
    return np.frombuffer(done.stdout, '<f4').copy()


def encode(sound, file, *options):
    file = pathlib.Path(file)
    file.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '1',
         '-i', '-', *options, str(file)],
        input=np.asarray(sound, '<f4').tobytes(), check=True)


def save(sound, file):
    """A WAV file, the same as ffmpeg writes, without a second for its start."""
    file = pathlib.Path(file)
    file.parent.mkdir(parents=True, exist_ok=True)
    steps = np.clip(np.rint(np.asarray(sound, '<f4') * 32768), -32768, 32767)
    with wave.open(str(file), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', ''))
        out.writeframes(steps.astype('<i2').tobytes())


def letters(text):
    """Only what can be heard: no case, no marks, no signs."""
    text = unicodedata.normalize('NFKD', text.lower().replace('ı', 'i').replace('ß', 'ss'))
    return ''.join(c for c in text if c.isalnum() or unicodedata.category(c) == 'Mc')


def envelope(sound):
    """The level, 200 times a second."""
    hop = RATE // 200
    e = np.sqrt((sound[:len(sound) // hop * hop].reshape(-1, hop).astype(float) ** 2).mean(1))
    return np.convolve(e, np.ones(5) / 5, 'same')


def rests(sound, shortest=14):
    """[(start, end)] of the rests, in seconds; [shortest] in 200ths of one."""
    level = envelope(sound)
    found, start = [], None
    for at, quiet in enumerate(list(level < np.percentile(level, 95) * REST) + [False]):
        if quiet and start is None:
            start = at
        if not quiet and start is not None:
            if at - start >= shortest:
                found.append((start / 200, at / 200))
            start = None
    return found


class Ears:
    """Whisper on this computer."""

    def __init__(self):
        import torch
        from transformers import WhisperForConditionalGeneration, WhisperProcessor
        self.torch = torch
        self.processor = WhisperProcessor.from_pretrained(MODEL)
        self.model = WhisperForConditionalGeneration.from_pretrained(
            MODEL, dtype=torch.float16).to('cuda').eval()

    def words(self, file, language):
        """[(word, start, end)] of a long reading, the times inside a piece
        reckoned by its letters.

        It is heard piece by piece, from rest to rest. In windows of half a
        minute Whisper went round in circles, in Hindi for up to half of a
        reading, and said nothing about where its lines end.
        """
        sound, slow = load(file), load(file, 16000)
        pieces, at = [], 0.0
        for start, end in [*rests(sound, 44), (len(sound) / RATE, None)]:
            if start - at > .08:
                pieces.append((at, start))
            at = end
        rest = np.zeros(6400, '<f4')
        # Alike long ones together: what is heard at once is made equally long.
        pieces.sort(key=lambda piece: piece[1] - piece[0])
        heard = self.texts(
            [np.concatenate([rest, slow[int(max(0, a - .05) * 16000):int((b + .05) * 16000)], rest])
             for a, b in pieces], language)
        found = []
        for (at, end), text in sorted(zip(pieces, heard)):
            parts = [part for part in text.split() if letters(part)]
            # A digit takes as long as a word of five letters.
            sizes = [sum(5 if c.isdigit() else 1 for c in letters(part)) for part in parts]
            for part, size in zip(parts, sizes):
                found.append((part, at, at + (end - at) * size / sum(sizes)))
                at, sizes = found[-1][2], sizes[1:]
        return found

    def texts(self, sounds, language):
        """What is heard in each of the short [sounds] (16000 a second)."""
        found = []
        for i in range(0, len(sounds), 24):
            asked = self.processor(
                sounds[i:i + 24], sampling_rate=16000, return_tensors='pt',
                return_attention_mask=True)
            with self.torch.no_grad():
                out = self.model.generate(
                    asked.input_features.to('cuda', self.torch.float16),
                    attention_mask=asked.attention_mask.to('cuda'),
                    language=language, task='transcribe', max_new_tokens=400, num_beams=1)
            found += [x.strip() for x in self.processor.batch_decode(out, skip_special_tokens=True)]
        return found
