"""Build Echo's phone aligner graph from charsiu/en_w2v2_fc_10ms (MIT).

Development-time only: needs torch, transformers and onnx, which Echo never
ships. Output is a *weightless* ONNX graph whose every weight is an external
reference into the publisher's own `model.safetensors` (byte offsets into that
file). Echo ships the small graph and downloads the weights from Hugging Face
(pinned revision + sha256); onnxruntime reads them in place. No converted
weights are ever hosted by us.

    python export_charsiu.py <dir with config.json + model.safetensors> <out dir>

Writes <out dir>/phone_fc10ms.onnx and verifies it against torch.

Source: huggingface.co/charsiu/en_w2v2_fc_10ms, refs/pr/1 @ 089fc50e944b97ef30b3f7c190692baf1a0a958d
  model.safetensors 377641832 bytes, sha256 78b7a727fafa7e82c86623d68da643c237bd14c4ea0adf2ac12baa9c20ca00f6
  (same weights as pytorch_model.bin @ main e9bf8dd..., sha256 6dc8a184...)

The model: wav2vec2-base whose last conv layer has stride 1 (one frame per
10 ms) and a linear head to 42 classes: 39 ARPAbet phones without stress,
[SIL], [UNK], [PAD]. Graph output: log-softmax, shape (1, frames, 42).
"""

from __future__ import annotations

import hashlib
import json
import shutil
import struct
import sys
import tempfile
from pathlib import Path

import numpy as np
import onnx
import torch
from onnx import numpy_helper
from transformers import Wav2Vec2Config, Wav2Vec2Model

SAFETENSORS_SHA256 = "78b7a727fafa7e82c86623d68da643c237bd14c4ea0adf2ac12baa9c20ca00f6"
WEIGHTS_FILE = "model.safetensors"
GRAPH_FILE = "phone_fc10ms.onnx"
_DTYPES = {"F32": np.float32}


class FrameClassifier(torch.nn.Module):
    def __init__(self, config: Wav2Vec2Config):
        super().__init__()
        self.wav2vec2 = Wav2Vec2Model(config)
        self.lm_head = torch.nn.Linear(config.hidden_size, config.vocab_size)

    def forward(self, input_values: torch.Tensor) -> torch.Tensor:
        hidden = self.wav2vec2(input_values).last_hidden_state
        return torch.log_softmax(self.lm_head(hidden), dim=-1)


def read_safetensors(path: Path) -> tuple[dict[str, np.ndarray], dict[str, tuple[int, int]]]:
    """Tensors and their absolute (offset, length) in the file."""
    raw = path.read_bytes()
    n = struct.unpack("<Q", raw[:8])[0]
    header = json.loads(raw[8:8 + n])
    header.pop("__metadata__", None)
    tensors, spans = {}, {}
    for name, info in header.items():
        a, b = info["data_offsets"]
        start = 8 + n + a
        tensors[name] = np.frombuffer(raw[start:8 + n + b], _DTYPES[info["dtype"]]).reshape(info["shape"])
        spans[name] = (start, b - a)
    return tensors, spans


def main() -> int:
    src, out_dir = Path(sys.argv[1]), Path(sys.argv[2])
    weights = src / WEIGHTS_FILE
    digest = hashlib.sha256(weights.read_bytes()).hexdigest()
    if digest != SAFETENSORS_SHA256:
        raise SystemExit(f"unexpected weights {digest}")
    tensors, spans = read_safetensors(weights)

    config = Wav2Vec2Config.from_pretrained(src)
    model = FrameClassifier(config)
    state = {k: torch.from_numpy(v.copy()) for k, v in tensors.items()}
    missing, unexpected = model.load_state_dict(state, strict=False)
    missing = [k for k in missing if "masked_spec_embed" not in k]
    unexpected = [k for k in unexpected if "masked_spec_embed" not in k]
    if missing or unexpected:
        raise SystemExit(f"weights don't fit: missing {missing[:5]} unexpected {unexpected[:5]}")
    model.eval()

    out_dir.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        full = Path(tmp) / "full.onnx"
        torch.onnx.export(
            model,
            (torch.randn(1, 16000 * 4),),
            str(full),
            input_names=["input_values"],
            output_names=["log_probs"],
            dynamic_axes={"input_values": {1: "samples"}, "log_probs": {1: "frames"}},
            opset_version=17,
            do_constant_folding=False,  # keep weights byte-identical to the checkpoint
            dynamo=False,
        )
        graph = onnx.load(str(full))

    # Point every initializer that equals a checkpoint tensor at its bytes in model.safetensors.
    def key(arr: np.ndarray) -> tuple[bytes, tuple[int, ...]]:
        return hashlib.sha1(np.ascontiguousarray(arr).tobytes()).digest(), tuple(arr.shape)

    by_bytes: dict[tuple[bytes, tuple[int, ...]], str] = {}
    for name, arr in tensors.items():
        by_bytes.setdefault(key(arr), name)
    external = embedded = embedded_bytes = 0
    for init in graph.graph.initializer:
        arr = numpy_helper.to_array(init)
        source = by_bytes.get(key(arr))
        if source is None or arr.dtype != np.float32:
            embedded += 1
            embedded_bytes += arr.nbytes
            continue
        offset, length = spans[source]
        init.ClearField("raw_data")
        del init.float_data[:]
        init.data_location = onnx.TensorProto.EXTERNAL
        del init.external_data[:]
        for k, v in (("location", WEIGHTS_FILE), ("offset", str(offset)), ("length", str(length))):
            entry = init.external_data.add()
            entry.key, entry.value = k, v
        external += 1
    out = out_dir / GRAPH_FILE
    onnx.save(graph, str(out))
    print(f"{external} weights point into {WEIGHTS_FILE}; {embedded} small constants embedded ({embedded_bytes} bytes)")

    # Verify the shipped arrangement: graph + untouched safetensors side by side.
    import onnxruntime as ort

    with tempfile.TemporaryDirectory() as tmp:
        shutil.copy(out, Path(tmp) / GRAPH_FILE)
        shutil.copy(weights, Path(tmp) / WEIGHTS_FILE)
        session = ort.InferenceSession(str(Path(tmp) / GRAPH_FILE), providers=["CPUExecutionProvider"])
        for seconds in (1.3, 7.0):
            x = torch.randn(1, int(16000 * seconds))
            with torch.no_grad():
                ref = model(x).numpy()
            got = session.run(None, {"input_values": x.numpy()})[0]
            err = float(np.abs(ref - got).max())
            print(f"{seconds}s: frames {got.shape[1]}, max |torch - onnx| = {err:.2e}")
            if err > 1e-3:
                raise SystemExit("ONNX output differs from torch")
        del session
    print(out, out.stat().st_size, hashlib.sha256(out.read_bytes()).hexdigest())
    return 0


if __name__ == "__main__":
    sys.exit(main())
