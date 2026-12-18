"""Who is speaking: WeSpeaker ResNet34 embeddings + agglomerative clustering.

Model: Wespeaker/wespeaker-voxceleb-resnet34-LM (CC BY 4.0, attribution in the
app's About and licences screen). Input: Kaldi-style 80-bin log-mel filterbank,
mean-normalised per utterance. Output: one 256-d vector per stretch of speech;
the same voice gives vectors pointing the same way.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from typing import Sequence

import numpy as np

from . import models

MODEL_ID = "wespeaker-resnet34"
SAMPLE_RATE = 16000
MIN_SPEECH_S = 1.0  # shorter stretches give unreliable embeddings
# Cosine similarity above which two clusters are the same voice. Chosen on the
# TIMIT sample (tests/test_speakers.py checks the separation it relies on).
SAME_SPEAKER = 0.45


def _mel(f: np.ndarray) -> np.ndarray:
    return 1127.0 * np.log(1.0 + f / 700.0)


def _mel_banks(num_bins: int, fft: int, sr: int, low: float = 20.0, high: float = 0.0) -> np.ndarray:
    """Kaldi's triangular mel filters (kaldi-native / torchaudio.compliance.kaldi)."""
    nyquist = sr / 2
    high = high if high > 0 else nyquist + high
    fft_bins = fft // 2
    bin_hz = sr / fft
    mel_low, mel_high = _mel(np.array(low)), _mel(np.array(high))
    delta = (mel_high - mel_low) / (num_bins + 1)
    mels = _mel(bin_hz * np.arange(fft_bins))
    banks = np.zeros((num_bins, fft_bins + 1), np.float32)
    for b in range(num_bins):
        left, center, right = mel_low + b * delta, mel_low + (b + 1) * delta, mel_low + (b + 2) * delta
        up = (mels - left) / (center - left)
        down = (right - mels) / (right - center)
        banks[b, :fft_bins] = np.maximum(0.0, np.minimum(up, down))
    return banks


_BANKS = _mel_banks(80, 512, SAMPLE_RATE)
_WINDOW = np.hamming(400).astype(np.float32)  # Kaldi "hamming": 0.54 - 0.46 cos(2 pi n / (N - 1))


def fbank(audio: np.ndarray) -> np.ndarray:
    """(frames, 80) log-mel energies like kaldi.fbank(dither=0, window_type='hamming'), mean-normalised."""
    x = audio.astype(np.float64) * 32768.0
    if x.shape[0] < 400:
        x = np.pad(x, (0, 400 - x.shape[0]))
    n = 1 + (x.shape[0] - 400) // 160  # snip_edges=True
    frames = np.lib.stride_tricks.sliding_window_view(x, 400)[::160][:n].copy()
    frames -= frames.mean(axis=1, keepdims=True)  # remove_dc_offset
    frames[:, 1:] -= 0.97 * frames[:, :-1]  # preemphasis, in place from the right
    frames[:, 0] -= 0.97 * frames[:, 0]
    frames *= _WINDOW
    power = np.abs(np.fft.rfft(frames, 512)) ** 2
    feats = np.log(np.maximum(power @ _BANKS.T.astype(np.float64), np.finfo(np.float32).eps)).astype(np.float32)
    return feats - feats.mean(axis=0, keepdims=True)


class SpeakerEmbedder:
    def __init__(self, threads: int | None = None):
        import onnxruntime as ort

        spec = models.require(MODEL_ID)
        opts = ort.SessionOptions()
        opts.intra_op_num_threads = threads or max(1, min(4, (os.cpu_count() or 4) // 2))
        self._session = ort.InferenceSession(str(spec.path(spec.files[0].path)), opts, providers=["CPUExecutionProvider"])
        self._input = self._session.get_inputs()[0].name

    def embed(self, audio: np.ndarray) -> np.ndarray:
        feats = fbank(audio)[None, :, :]
        emb = self._session.run(None, {self._input: feats})[0][0].astype(np.float32)
        return emb / (np.linalg.norm(emb) + 1e-9)


@dataclass
class Clustering:
    labels: list[int]  # cluster per input, numbered by first appearance
    similarity_to_own: list[float]  # cosine to own cluster centroid: low means unsure


def cluster(embeddings: Sequence[np.ndarray], weights: Sequence[float], threshold: float = SAME_SPEAKER, max_speakers: int = 8) -> Clustering:
    """Average-linkage agglomerative clustering on cosine similarity.

    Merges the most similar pair of clusters while their similarity is above
    `threshold`, and keeps merging past it while there are more than
    `max_speakers` clusters.
    """
    n = len(embeddings)
    if n == 0:
        return Clustering([], [])
    vecs = np.stack(embeddings).astype(np.float64)
    w = np.asarray(weights, np.float64)
    members: list[list[int]] = [[i] for i in range(n)]
    sums = [vecs[i] * w[i] for i in range(n)]

    def centroid(c: int) -> np.ndarray:
        v = sums[c]
        return v / (np.linalg.norm(v) + 1e-12)

    alive = list(range(n))
    while len(alive) > 1:
        cents = np.stack([centroid(c) for c in alive])
        sim = cents @ cents.T
        np.fill_diagonal(sim, -np.inf)
        a, b = np.unravel_index(int(np.argmax(sim)), sim.shape)
        best = sim[a, b]
        if best < threshold and len(alive) <= max_speakers:
            break
        ca, cb = alive[a], alive[b]
        members[ca] += members[cb]
        sums[ca] = sums[ca] + sums[cb]
        alive.remove(cb)

    label_of = {}
    for c in alive:
        for i in members[c]:
            label_of[i] = c
    order: dict[int, int] = {}
    labels = []
    for i in range(n):
        c = label_of[i]
        order.setdefault(c, len(order))
        labels.append(order[c])
    sims = [float(vecs[i] @ centroid(label_of[i])) for i in range(n)]
    return Clustering(labels, sims)
