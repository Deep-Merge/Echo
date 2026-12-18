"""Run a wav2vec2-style ONNX model over long audio in overlapping windows."""

from __future__ import annotations

import math
import os
from pathlib import Path
from typing import Callable

import numpy as np

SAMPLE_RATE = 16000


class FrameModel:
    """Audio (16 kHz mono float32) in, per-frame log-probabilities out.

    Long audio is processed in windows with discarded context on each side:
    attention needs context, and its memory grows with the square of the window.
    """

    def __init__(
        self,
        model_path: str | Path,
        frame_samples: int,
        *,
        window_s: float = 20.0,
        context_s: float = 1.5,
        outputs_log_probs: bool = False,
        threads: int | None = None,
    ):
        import onnxruntime as ort

        opts = ort.SessionOptions()
        opts.intra_op_num_threads = threads or max(1, min(8, (os.cpu_count() or 4) // 2))
        opts.inter_op_num_threads = 1
        opts.graph_optimization_level = ort.GraphOptimizationLevel.ORT_ENABLE_ALL
        self._session = ort.InferenceSession(str(model_path), opts, providers=["CPUExecutionProvider"])
        self._input = self._session.get_inputs()[0].name
        self.frame_samples = frame_samples
        self.frame_s = frame_samples / SAMPLE_RATE
        self._window = int(window_s * SAMPLE_RATE) // frame_samples * frame_samples
        self._context = int(context_s * SAMPLE_RATE) // frame_samples * frame_samples
        self._log_probs = outputs_log_probs

    def __call__(self, audio: np.ndarray, check: Callable[[], None] = lambda: None) -> np.ndarray:
        n = audio.shape[0]
        fs = self.frame_samples
        total = max(1, n // fs)
        out: np.ndarray | None = None
        start = 0
        while start < n:
            check()
            a = max(0, start - self._context)
            b = min(n, start + self._window + self._context)
            chunk = audio[a:b]
            if chunk.shape[0] < 800:  # shorter than the receptive field
                chunk = np.pad(chunk, (0, 800 - chunk.shape[0]))
            logp = self._run(chunk)
            if out is None:
                out = np.empty((total, logp.shape[1]), np.float32)
            skip = (start - a) // fs
            first = start // fs
            last = min(total, (start + self._window) // fs)
            take = max(0, min(last - first, logp.shape[0] - skip))
            out[first:first + take] = logp[skip:skip + take]
            if first + take < last:  # the model returned a frame or two fewer
                out[first + take:last] = logp[-1]
            start += self._window
        assert out is not None
        return out

    def _run(self, chunk: np.ndarray) -> np.ndarray:
        x = chunk.astype(np.float32)
        x = (x - x.mean()) / math.sqrt(float(x.var()) + 1e-7)
        y = self._session.run(None, {self._input: x[None, :]})[0][0]
        if self._log_probs:
            return y
        y = y - y.max(axis=1, keepdims=True)
        return y - np.log(np.exp(y).sum(axis=1, keepdims=True))
