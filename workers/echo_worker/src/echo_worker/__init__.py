"""Echo lesson pipeline worker.

Runs as a child process of the Echo app and speaks JSON lines over stdio
(see protocol.py). Heavy dependencies are imported lazily by the methods
that need them so the worker starts fast and answers `ping` immediately.
"""

__version__ = "0.1.0"
PROTOCOL_VERSION = 1
