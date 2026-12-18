"""Where the worker keeps its data.

Everything lives under one root so the app can show (and clear) it:
  %LOCALAPPDATA%\\Echo\\models\\<model id>\\<revision>\\...

`ECHO_DATA_DIR` overrides the root (tests, portable installs).
"""

from __future__ import annotations

import os
from pathlib import Path


def data_root() -> Path:
    override = os.environ.get("ECHO_DATA_DIR")
    if override:
        return Path(override)
    base = os.environ.get("LOCALAPPDATA") or str(Path.home() / "AppData" / "Local")
    return Path(base) / "Echo"


def models_dir() -> Path:
    return data_root() / "models"
