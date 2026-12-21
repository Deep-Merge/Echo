"""Model registry and verified, resumable downloads.

Every model is pinned to a Hugging Face commit and every file to its exact
size plus a content hash: sha256 for LFS files, the git blob id (sha1 of
"blob <size>\\0" + bytes) for small ones. A download goes to `<file>.part`;
an interrupted one resumes with an HTTP Range request. A file only gets its
final name after its hash matches, so a present file is a good file.
"""

from __future__ import annotations

import hashlib
import os
import shutil
import socket
import time
import urllib.error
import urllib.request
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Callable

from .paths import models_dir
from .protocol import Cancelled, ErrorCode, WorkerError

_CHUNK = 1 << 20
_TIMEOUT_S = 30
_RETRIES = 4


@dataclass(frozen=True)
class ModelFile:
    path: str
    size: int
    sha256: str | None = None
    git_oid: str | None = None


@dataclass(frozen=True)
class ModelSpec:
    id: str
    repo: str
    revision: str
    files: tuple[ModelFile, ...]
    license: str
    purpose: str
    # "required": imports need it; "optional": better results when present;
    # "evaluation": developer comparisons only, hidden in the app.
    role: str = "optional"

    @property
    def size(self) -> int:
        return sum(f.size for f in self.files)

    @property
    def directory(self) -> Path:
        return models_dir() / self.id / self.revision

    def path(self, file: str) -> Path:
        return self.directory / file


_WHISPER_TOKENIZER = ModelFile("tokenizer.json", 2128466, git_oid="15d7bdf9ba25718ca2504eec6a8f02bc55af0a6a")
_WHISPER_VOCAB = ModelFile("vocabulary.txt", 422309, git_oid="ee695b8d3e3c10d488304e04468efec4ca27554a")

REGISTRY: dict[str, ModelSpec] = {
    m.id: m
    for m in (
        ModelSpec(
            id="whisper-small.en",
            repo="Systran/faster-whisper-small.en",
            revision="d1d751a5f8271d482d14ca55d9e2deeebbae577f",
            files=(
                ModelFile("config.json", 2657, git_oid="ced3fd5bbb3e9f7664658065d2d36164712cf1d5"),
                ModelFile("model.bin", 483545366, sha256="62b2a45b05ee59acb4a5341b33ee35e041395d378d418a18acfe4c9e768ee37a"),
                _WHISPER_TOKENIZER,
                _WHISPER_VOCAB,
            ),
            license="MIT",
            purpose="Transcription (English, fast)",
            role="required",
        ),
        ModelSpec(
            id="whisper-medium.en",
            repo="Systran/faster-whisper-medium.en",
            revision="a29b04bd15381511a9af671baec01072039215e3",
            files=(
                ModelFile("config.json", 2643, git_oid="094bf1535b71e750d2c721808455dbb34237db98"),
                ModelFile("model.bin", 1527904330, sha256="11b220779aea4c6f3ce9d2549c8a95ea869ed84066864b999531ef53e594fe5b"),
                _WHISPER_TOKENIZER,
                _WHISPER_VOCAB,
            ),
            license="MIT",
            purpose="Transcription (English, more accurate, slower)",
            # Nothing in the app asks for it (imports use small.en): kept for
            # comparing transcripts offline, and out of Settings.
            role="evaluation",
        ),
        ModelSpec(
            id="charsiu-en-fc10ms",
            repo="charsiu/en_w2v2_fc_10ms",
            # refs/pr/1: the publisher's repo with a safetensors copy of the main weights.
            revision="089fc50e944b97ef30b3f7c190692baf1a0a958d",
            files=(
                ModelFile("model.safetensors", 377641832, sha256="78b7a727fafa7e82c86623d68da643c237bd14c4ea0adf2ac12baa9c20ca00f6"),
            ),
            license="MIT",
            purpose="Word and sound timing (forced alignment)",
            role="required",
        ),
        ModelSpec(
            id="wespeaker-resnet34",
            repo="Wespeaker/wespeaker-voxceleb-resnet34-LM",
            revision="f0c48c298fd835726c27956a5d617bad7115627e",
            files=(
                ModelFile("voxceleb_resnet34_LM.onnx", 26530309, sha256="7bb2f06e9df17cdf1ef14ee8a15ab08ed28e8d0ef5054ee135741560df2ec068"),
            ),
            license="CC-BY-4.0",
            purpose="Telling speakers apart",
        ),
        ModelSpec(
            id="kokoro-82m-v1.0",
            repo="onnx-community/Kokoro-82M-v1.0-ONNX",
            revision="1939ad2a8e416c0acfeecc08a694d14ef25f2231",
            files=(
                ModelFile("onnx/model.onnx", 325532232, sha256="8fbea51ea711f2af382e88c833d9e288c6dc82ce5e98421ea61c058ce21a34cb"),
                # The voices Echo offers (tts.VOICES), 510 style rows each.
                ModelFile("voices/af_heart.bin", 522240, sha256="d583ccff3cdca2f7fae535cb998ac07e9fcb90f09737b9a41fa2734ec44a8f0b"),
                ModelFile("voices/af_bella.bin", 522240, sha256="f69d836209b78eb8c66e75e3cda491e26ea838a3674257e9d4e5703cbaf55c8b"),
                ModelFile("voices/af_nicole.bin", 522240, sha256="cd2191ab31b914ed7b318416b0e4440fdf392ddad9106a060819aa600a64f59a"),
                ModelFile("voices/am_michael.bin", 522240, sha256="1d1f21dd8da39c30705cd4c75d039d265e9bc4a2a93ed09bc9e1b1225eb95ba1"),
                ModelFile("voices/am_puck.bin", 522240, sha256="fcf73c989033e9233e0b98713eca600c8c74dcc1614b37009d5450ff4a2274a0"),
                ModelFile("voices/am_fenrir.bin", 522240, sha256="c27989f741f7ee34d273a39d8a595cc0837d35f5ced9a29b7cc162614616df43"),
            ),
            license="Apache-2.0",
            purpose="Speaking script lessons in an American English voice",
        ),
        ModelSpec(
            id="wav2vec2-base-960h",
            repo="onnx-community/wav2vec2-base-960h-ONNX",
            revision="729c1a6730fb549c20a1c73a3d3f96f11020225e",
            files=(
                ModelFile("onnx/model.onnx", 377911891, sha256="00b7cc69516c1ab63c429e63a2b543e4d42bb77441ec5b98ee935de175b00de1"),
            ),
            license="Apache-2.0",
            purpose="Letter timing (alternative aligner, evaluation only)",
            role="evaluation",
        ),
        ModelSpec(
            id="wav2vec2-base-960h-int8",
            repo="onnx-community/wav2vec2-base-960h-ONNX",
            revision="729c1a6730fb549c20a1c73a3d3f96f11020225e",
            files=(
                ModelFile("onnx/model_int8.onnx", 95212776, sha256="2aa77535eea4282df0374ff011c330e7abd84010f5d0cc079e5ed6c8ede2b6c5"),
            ),
            license="Apache-2.0",
            purpose="Letter timing (alternative aligner, quantized, evaluation only)",
            role="evaluation",
        ),
    )
}


def get(model_id: str) -> ModelSpec:
    spec = REGISTRY.get(model_id)
    if spec is None:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Unknown model `{model_id}`.")
    return spec


def endpoint() -> str:
    return os.environ.get("ECHO_HF_ENDPOINT", "https://huggingface.co").rstrip("/")


def url_for(spec: ModelSpec, file: ModelFile) -> str:
    return f"{endpoint()}/{spec.repo}/resolve/{spec.revision}/{file.path}"


# -- status -------------------------------------------------------------------


def file_state(spec: ModelSpec, file: ModelFile) -> tuple[str, int]:
    final = spec.path(file.path)
    if final.is_file() and final.stat().st_size == file.size:
        return "installed", file.size
    part = final.with_name(final.name + ".part")
    if part.is_file():
        return "partial", min(part.stat().st_size, file.size)
    return "missing", 0


def status(spec: ModelSpec) -> dict[str, Any]:
    states = [file_state(spec, f) for f in spec.files]
    have = sum(n for _, n in states)
    if all(s == "installed" for s, _ in states):
        state = "installed"
    elif have > 0:
        state = "partial"
    else:
        state = "missing"
    return {
        "id": spec.id,
        "state": state,
        "bytes": have,
        "size": spec.size,
        "license": spec.license,
        "purpose": spec.purpose,
        "role": spec.role,
        "revision": spec.revision,
        "path": str(spec.directory),
    }


def is_installed(spec: ModelSpec) -> bool:
    return all(file_state(spec, f)[0] == "installed" for f in spec.files)


def require(model_id: str) -> ModelSpec:
    spec = get(model_id)
    if not is_installed(spec):
        raise WorkerError(
            ErrorCode.MODEL_MISSING,
            f"{spec.purpose} needs the {spec.id} model, which isn't downloaded yet.",
            f"Download `{spec.id}` ({spec.size / 1e6:.0f} MB) in Settings > Models.",
        )
    return spec


# -- download -----------------------------------------------------------------


class _Hasher:
    def __init__(self, file: ModelFile):
        if file.sha256:
            self._h = hashlib.sha256()
            self.expected = file.sha256
        else:
            self._h = hashlib.sha1()
            self._h.update(f"blob {file.size}\0".encode())
            self.expected = file.git_oid or ""

    def update(self, data: bytes) -> None:
        self._h.update(data)

    def ok(self) -> bool:
        return not self.expected or self._h.hexdigest() == self.expected


ProgressFn = Callable[[int, int], None]


def download(
    spec: ModelSpec,
    *,
    progress: ProgressFn | None = None,
    cancelled: Callable[[], bool] = lambda: False,
) -> dict[str, Any]:
    """Download every missing file of `spec`. Safe to call again after any failure."""
    spec.directory.mkdir(parents=True, exist_ok=True)
    total = spec.size
    done = sum(file_state(spec, f)[1] for f in spec.files)
    missing = total - done
    free = shutil.disk_usage(spec.directory).free
    if free < missing + 64 * 1024 * 1024:
        raise WorkerError(
            ErrorCode.DISK_FULL,
            f"Not enough disk space for {spec.id}: {missing / 1e6:.0f} MB needed, {free / 1e6:.0f} MB free.",
            f"Free up space on the drive with {spec.directory.anchor}.",
        )

    base = 0
    for file in spec.files:
        if file_state(spec, file)[0] == "installed":
            base += file.size
            continue
        _download_file(
            spec,
            file,
            progress=(lambda n, b=base: progress(b + n, total)) if progress else None,
            cancelled=cancelled,
        )
        base += file.size
    if progress:
        progress(total, total)
    return status(spec)


def _download_file(spec: ModelSpec, file: ModelFile, *, progress: ProgressFn | None, cancelled: Callable[[], bool]) -> None:
    final = spec.path(file.path)
    final.parent.mkdir(parents=True, exist_ok=True)
    part = final.with_name(final.name + ".part")
    attempt = 0
    while True:
        try:
            _fetch(spec, file, part, progress, cancelled)
            break
        except (urllib.error.URLError, socket.timeout, ConnectionError, TimeoutError) as e:
            if isinstance(e, urllib.error.HTTPError) and e.code not in (408, 425, 429, 500, 502, 503, 504):
                raise WorkerError(
                    ErrorCode.NETWORK,
                    f"The download server refused {file.path} (HTTP {e.code}).",
                    "Try again later. If it keeps failing, Echo may need an update.",
                ) from None
            attempt += 1
            if attempt > _RETRIES:
                raise WorkerError(
                    ErrorCode.NETWORK,
                    f"Couldn't download {spec.id}: {getattr(e, 'reason', e)}.",
                    "Check your internet connection. The download resumes where it stopped.",
                ) from None
            for _ in range(int(2 ** attempt * 10)):
                if cancelled():
                    raise Cancelled() from None
                time.sleep(0.1)

    hasher = _Hasher(file)
    with part.open("rb") as fh:
        while chunk := fh.read(_CHUNK):
            if cancelled():
                raise Cancelled()
            hasher.update(chunk)
    if not hasher.ok():
        part.unlink(missing_ok=True)
        raise WorkerError(
            ErrorCode.CHECKSUM,
            f"{spec.id}/{file.path} arrived damaged (checksum mismatch).",
            "Try the download again; it starts this file over.",
        )
    os.replace(part, final)


def _fetch(spec: ModelSpec, file: ModelFile, part: Path, progress: ProgressFn | None, cancelled: Callable[[], bool]) -> None:
    have = part.stat().st_size if part.exists() else 0
    if have > file.size:
        part.unlink()
        have = 0
    if have == file.size:
        return
    request = urllib.request.Request(url_for(spec, file), headers={"User-Agent": "echo-worker"})
    if have:
        request.add_header("Range", f"bytes={have}-")
    with urllib.request.urlopen(request, timeout=_TIMEOUT_S) as response:
        if have and response.status != 206:
            have = 0  # server ignored the range: start over
        mode = "ab" if have else "wb"
        with part.open(mode) as out:
            while True:
                if cancelled():
                    raise Cancelled()
                chunk = response.read(_CHUNK)
                if not chunk:
                    break
                out.write(chunk)
                have += len(chunk)
                if have > file.size:
                    break
                if progress:
                    progress(have)
    if have != file.size:
        if have > file.size:
            part.unlink(missing_ok=True)
        raise ConnectionError(f"got {have} of {file.size} bytes")


def remove(spec: ModelSpec) -> dict[str, Any]:
    shutil.rmtree(spec.directory, ignore_errors=True)
    return status(spec)
