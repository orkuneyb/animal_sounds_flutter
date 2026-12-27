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
        """[(word, start, end)] of a long reading."""
        from transformers import pipeline
        listen = pipeline(
            'automatic-speech-recognition', model=self.model,
            tokenizer=self.processor.tokenizer,
            feature_extractor=self.processor.feature_extractor,
            dtype=self.torch.float16, device='cuda')
        heard = listen(
            {'raw': load(file, 16000), 'sampling_rate': 16000}, chunk_length_s=28,
            stride_length_s=4, batch_size=1, return_timestamps='word',
            # One beam: five, the default here, took four times as long, and the
            # words only have to say about where a line ends.
            generate_kwargs={'language': language, 'task': 'transcribe', 'num_beams': 1})
        found, last = [], 0.0
        for part in heard['chunks']:
            start, end = part['timestamp']
            start = last if start is None else start
            end = start + .3 if end is None else end
            last = end
            if letters(part['text']):
                found.append((part['text'].strip(), start, end))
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
                    language=language, task='transcribe', max_new_tokens=120, num_beams=1)
            found += [x.strip() for x in self.processor.batch_decode(out, skip_special_tokens=True)]
        return found
