"""Says which of two texts a clip fits better, where Whisper wrote down another
number than the one to say.

which.py <language> '<id> | <words to say> => <words heard>' ...
which.py <language> control
    The proof that it can tell: 42 clips against the sentence of another animal
    that is nearest to their own.

Whisper writes the likeliest text and shortens numbers on its way ("3.5" for
three to six and a half). Here it only has to judge both texts. The number
printed is how far ahead the right one is; below 0 the other one fits better.
"""
import random
import re
import sys

import numpy as np

import lines as script
from audio import RAW, Ears, load


class Judge:
    def __init__(self, language):
        self.folder = RAW / language / 'clips'
        # Without the marks for stress and Arabic vowels, which nobody writes.
        self.said = {x[0]: re.sub('[\u0301\u064b-\u0652]', '', x[2]) for x in script.lines(language)}
        self.ears = Ears()
        self.tokens = self.ears.processor.tokenizer
        self.tokens.set_prefix_tokens(language=language, task='transcribe', predict_timestamps=False)

    def lead(self, name, other):
        """How much better the clip fits its own text than the [other] one."""
        torch, model = self.ears.torch, self.ears.model
        rest = np.zeros(8000, '<f4')
        sound = np.concatenate([rest, load(self.folder / f'{name}.wav', 16000), rest])
        asked = self.ears.processor(sound, sampling_rate=16000, return_tensors='pt')
        found = []
        with torch.no_grad():
            heard = model.get_encoder()(asked.input_features.to('cuda', torch.float16))
            for text in (self.said[name], other):
                ids = torch.tensor([self.tokens(text).input_ids]).to('cuda')
                each = model(encoder_outputs=heard, decoder_input_ids=ids[:, :-1]).logits
                each = each.float().log_softmax(-1)[0].gather(1, ids[0, 1:, None])
                # The first three only name the language and the task.
                found.append(float(each[3:].sum()))
        return found[0] - found[1]


def control(judge):
    choose = random.Random(3)
    for kind in ('_lifespan', '_size', '_weight'):
        names = [n for n in judge.said if n.endswith(kind)]
        leads = []
        for name in choose.sample(names, 14):
            own = judge.said[name].split()

            def far(other):
                words = other.split()
                return abs(len(words) - len(own)) * 9 + sum(a != b for a, b in zip(words, own))
            others = {judge.said[n] for n in names} - {judge.said[name]}
            leads.append(judge.lead(name, min(sorted(others), key=far)))
        print(kind, sum(x > 0 for x in leads), 'of 14 fit their own text, by', round(min(leads), 1), 'or more')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    judge = Judge(sys.argv[1])
    if sys.argv[2:] == ['control']:
        control(judge)
    else:
        for asked in sys.argv[2:]:
            name, texts = (x.strip() for x in asked.split('|', 1))
            say, heard = (x.strip() for x in texts.split('=>'))
            text = judge.said[name]
            assert say in text, f'{name}: {text}'
            print(round(judge.lead(name, text.replace(say, heard, 1)), 1), name, '|', text, '|', heard)
