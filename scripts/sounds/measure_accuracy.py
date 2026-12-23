"""Measures how much a sound resembles the animal it stands for.

Usage (from the project root, inside build/audio-venv):
    python scripts/sounds/measure_accuracy.py app                   the sounds in the app
    python scripts/sounds/measure_accuracy.py build/gen --out gen   candidates, <folder>/<animal>/*.mp3

"--keep" measures only sounds that are not in the report yet; "--quick" leaves out the second model. Needs the recordings of fetch_references.py. Writes
animal-sound-research/reports/accuracy_<name>.json. For every sound:

  ref_rank    the sound is compared with real recordings of all 153 animals
              (BioLingual embeddings); place of its own animal, 1 = nearest.
              None when there are no real recordings to compare with.
  text_rank   place of its own name among the 153 animal names (BioLingual)
  clap_rank   the same with a second, independent model (LAION CLAP)
  heard       what a general sound classifier (AudioSet) hears, best four
  speech, music   how sure that classifier is of human voice or music

"baseline" holds the same places for the real recordings themselves, each
left out in turn: a sound can hardly be expected to do better than a real
one. The numbers are evidence, not proof: the models know common animals
well and rare ones badly, which is why the baseline stands beside them.
"""
import concurrent.futures
import json
import pathlib
import subprocess
import sys
import time

import librosa
import numpy as np
import torch
from transformers import (AutoFeatureExtractor, ASTForAudioClassification, ClapModel, ClapProcessor)

ROOT = pathlib.Path(__file__).resolve().parents[2]
REPORTS = ROOT / "animal-sound-research" / "reports"
REFERENCES = ROOT / "build" / "sound_references"
RATE = 48000
DEVICE = "cuda" if torch.cuda.is_available() else "cpu"


def tensor(output):
    return output if torch.is_tensor(output) else output.pooler_output


class Clap:
    def __init__(self, name: str):
        self.model = ClapModel.from_pretrained(name).to(DEVICE).eval()
        self.processor = ClapProcessor.from_pretrained(name)
        self.filters = torch.tensor(self.processor.feature_extractor.mel_filters_slaney, dtype=torch.float32,
                                    device=DEVICE)

    def mel(self, wave: np.ndarray) -> torch.Tensor:
        """The model's own input picture (10 s, 64 bands), computed on the graphics card: the processor
        of the library gives the same numbers but takes half a second per sound."""
        size = 10 * RATE
        wave = wave[:size] if len(wave) else np.zeros(size, dtype=np.float32)
        wave = np.tile(wave, max(1, size // len(wave)))
        full = torch.zeros(size, device=DEVICE)
        full[:len(wave)] = torch.from_numpy(wave).to(DEVICE)
        power = torch.stft(full, 1024, 480, window=torch.hann_window(1024, device=DEVICE), center=True,
                           pad_mode="reflect", return_complex=True).abs() ** 2
        return 10 * torch.log10(torch.clamp(power.T @ self.filters, min=1e-10))

    @torch.no_grad()
    def audio(self, waves: list) -> np.ndarray:
        rows = []
        for i in range(0, len(waves), 16):
            batch = torch.stack([self.mel(w) for w in waves[i:i + 16]])[:, None]
            rows.append(tensor(self.model.get_audio_features(
                input_features=batch, is_longer=torch.zeros(len(batch), 1, dtype=torch.bool, device=DEVICE))).cpu())
        out = torch.cat(rows).numpy()
        return out / np.linalg.norm(out, axis=1, keepdims=True)

    @torch.no_grad()
    def text(self, texts: list) -> np.ndarray:
        batch = self.processor(text=texts, return_tensors="pt", padding=True)
        out = tensor(self.model.get_text_features(**{k: v.to(DEVICE) for k, v in batch.items()})).cpu().numpy()
        return out / np.linalg.norm(out, axis=1, keepdims=True)


def loudest(wave: np.ndarray, seconds: float = 5.0) -> np.ndarray:
    """The part with the most energy above 100 Hz, for long field recordings."""
    length = int(seconds * RATE)
    if len(wave) <= length:
        return wave
    steps = np.diff(wave, prepend=wave[0]) ** 2
    energy = steps[:len(steps) // 4800 * 4800].reshape(-1, 4800).sum(axis=1)
    window = int(seconds * 10)
    sums = np.convolve(energy, np.ones(window), "valid")
    start = int(sums.argmax()) * 4800
    return wave[start:start + length]


def load(path: pathlib.Path) -> np.ndarray:
    run = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE),
                          "-f", "f32le", "-"], capture_output=True)
    wave = np.frombuffer(run.stdout, dtype=np.float32).copy()
    peak = np.abs(wave).max() if len(wave) else 0
    return wave / peak * 0.7 if peak > 0 else wave


def place(scores: np.ndarray, index: int) -> int:
    return int((scores > scores[index]).sum()) + 1


def main() -> int:
    folder = sys.argv[1]
    name = sys.argv[sys.argv.index("--out") + 1] if "--out" in sys.argv else "app"
    animals = {a["id"]: a for a in json.loads((ROOT / "docs/animal-art/animals.json").read_text(encoding="utf-8"))
               if a["app_index"] is not None}
    taxa = json.loads((REPORTS / "reference_taxa.json").read_text(encoding="utf-8"))
    ids = sorted(taxa)
    if folder == "app":
        clips = [(p.stem, p) for p in sorted((ROOT / "assets/animal_sounds").glob("*.mp3"))]
    else:
        clips = [(p.parent.name, p) for p in sorted((ROOT / folder).glob("*/*.mp3")) if p.parent.name in taxa]

    out = REPORTS / f"accuracy_{name}.json"
    done = json.loads(out.read_text(encoding="utf-8")) if "--keep" in sys.argv and out.exists() else []
    finished = {r["file"] for r in done}
    clips = [c for c in clips if str(c[1].relative_to(ROOT)).replace("\\", "/") not in finished]
    start = time.time()

    def stage(text: str) -> None:
        print(f"[{time.time() - start:5.0f} s] {text}", file=sys.stderr, flush=True)

    cache = ROOT / "build" / "reference_embeddings.npz"
    bio = Clap("davidrrobinson/BioLingual")
    files = [(i, p) for i in ids for p in sorted((REFERENCES / i).glob("*.wav"))]
    keys = [f"{i}/{p.name}:{p.stat().st_size}:{int(p.stat().st_mtime)}" for i, p in files]
    stored = np.load(cache, allow_pickle=False) if cache.exists() else None
    known = dict(zip(stored["keys"].tolist(), stored["vectors"])) if stored is not None else {}
    fresh = [n for n, key in enumerate(keys) if key not in known]
    if fresh:
        with concurrent.futures.ThreadPoolExecutor(6) as pool:
            parts = list(pool.map(lambda n: loudest(load(files[n][1])), fresh))
        for n, vector in zip(fresh, bio.audio(parts)):
            known[keys[n]] = vector
        np.savez(cache, keys=np.array(list(known)), vectors=np.stack(list(known.values())))
    ref = np.stack([known[key] for key in keys])
    owner = np.array([ids.index(i) for i, _ in files])
    stage(f"{len(files)} references ready")

    def nearness(vector: np.ndarray, skip: int = -1) -> np.ndarray:
        """Mean similarity to the two nearest recordings of every animal."""
        similarity = ref @ vector
        if skip >= 0:
            similarity[skip] = -9
        out = np.full(len(ids), -9.0)
        for k in range(len(ids)):
            own = np.sort(similarity[owner == k])[::-1]
            own = own[own > -5]
            if len(own):
                out[k] = own[:2].mean()
        return out

    prompts = [f"the sound of a {taxa[i][0]}, {i.replace('_', ' ')}" for i in ids]
    names_bio = bio.text(prompts)
    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        waves = list(pool.map(load, [p for _, p in clips]))
    vectors = bio.audio(waves)
    stage(f"{len(clips)} sounds embedded")
    base = {}
    for k, (animal, _) in enumerate(files):
        near = nearness(ref[k], skip=k)
        me = ids.index(animal)
        base.setdefault(animal, []).append([place(near, me) if near[me] > -5 else None, place(names_bio @ ref[k], me)])
    del bio
    torch.cuda.empty_cache()

    stage("baseline done")
    names_clap, clap_vectors = names_bio, vectors
    if "--quick" not in sys.argv:
        clap = Clap("laion/larger_clap_general")
        names_clap = clap.text([f"This is a sound of {i.replace('_', ' ')}." for i in ids])
        clap_vectors = clap.audio(waves)
        del clap
        torch.cuda.empty_cache()

    stage("second model done")
    extractor = AutoFeatureExtractor.from_pretrained("MIT/ast-finetuned-audioset-10-10-0.4593")
    ast = ASTForAudioClassification.from_pretrained("MIT/ast-finetuned-audioset-10-10-0.4593").to(DEVICE).eval()
    label = ast.config.id2label
    rows = []
    for n, (animal, path) in enumerate(clips):
        me = ids.index(animal)
        near = nearness(vectors[n])
        text, second = names_bio @ vectors[n], names_clap @ clap_vectors[n]
        with torch.no_grad():
            inputs = extractor(librosa.resample(waves[n], orig_sr=RATE, target_sr=16000), sampling_rate=16000,
                               return_tensors="pt")
            chance = torch.sigmoid(ast(inputs["input_values"].to(DEVICE)).logits[0]).cpu().numpy()
        best = chance.argsort()[::-1][:4]
        by_name = {label[k]: float(chance[k]) for k in range(len(chance))}
        rows.append({
            "animal": animal, "file": str(path.relative_to(ROOT)).replace("\\", "/"),
            "seconds": round(len(waves[n]) / RATE, 2), "references": int((owner == me).sum()),
            "ref_rank": place(near, me) if near[me] > -5 else None,
            "ref_similarity": round(float(near[me]), 3) if near[me] > -5 else None,
            "ref_nearest": [ids[k] for k in near.argsort()[::-1][:3]],
            "text_rank": place(text, me), "text_best": [ids[k] for k in text.argsort()[::-1][:3]],
            "clap_rank": place(second, me), "clap_best": [ids[k] for k in second.argsort()[::-1][:3]],
            "heard": [f"{label[k]} {chance[k]:.2f}" for k in best],
            "speech": round(max(by_name.get("Speech", 0), by_name.get("Male speech, man speaking", 0),
                                by_name.get("Child speech, kid speaking", 0)), 2),
            "music": round(by_name.get("Music", 0), 2),
            "baseline_ref_rank": sorted(b[0] for b in base.get(animal, []) if b[0]),
            "baseline_text_rank": sorted(b[1] for b in base.get(animal, [])),
        })
    rows = sorted(done + rows, key=lambda r: r["file"])
    out.write_text(json.dumps(rows, indent=1) + "\n", encoding="utf-8", newline="\n")
    for r in rows:
        print(f"{r['file'].split('/', 2)[-1]:34} ref {str(r['ref_rank']):>4} ({r['references']}) text {r['text_rank']:>3} "
              f"clap {r['clap_rank']:>3} | {', '.join(r['ref_nearest'])} | {', '.join(r['heard'][:3])}"
              + (f" | base {r['baseline_ref_rank']}" if r["baseline_ref_rank"] else "")
              + (f" SPEECH {r['speech']}" if r["speech"] > 0.2 else "") + (f" MUSIC {r['music']}" if r["music"] > 0.2 else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
