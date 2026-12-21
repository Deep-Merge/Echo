"""Models kept loaded between interactive requests (Studio takes, Editor re-timing).

Loading Whisper or the aligner takes seconds; a take should come back in
about one. Instances are created once per process and shared across lanes:
onnxruntime sessions and CTranslate2 models accept concurrent calls.
"""

from __future__ import annotations

import threading
from typing import Any, Callable, TypeVar

T = TypeVar("T")

_lock = threading.Lock()
_models: dict[Any, Any] = {}


def get(key: Any, factory: Callable[[], T]) -> T:
    with _lock:
        if key not in _models:
            _models[key] = factory()
        return _models[key]


def forget(prefix: str | None = None) -> None:
    """Drops loaded models (all, or those whose key starts with `prefix`), e.g. after a model is removed."""
    with _lock:
        for key in [k for k in _models if prefix is None or str(k).startswith(prefix)]:
            del _models[key]


def aligner():
    from .phonealign import PhoneAligner

    return get("aligner", PhoneAligner.installed)


def transcriber(model_id: str):
    from .asr import Transcriber

    return get(f"asr:{model_id}", lambda: Transcriber(model_id))
