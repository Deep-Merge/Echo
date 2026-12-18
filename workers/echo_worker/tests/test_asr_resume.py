import json

import numpy as np

from echo_worker.asr import Segment, Word, transcribe_resumable


class FakeTranscriber:
    """Pretends each second of audio holds one word."""

    def __init__(self):
        self.calls = []

    def transcribe(self, audio, *, offset=0.0, initial_prompt=None):
        self.calls.append((round(offset, 3), initial_prompt))
        n = int(audio.size / 16000)
        for k in range(0, n, 2):
            t = offset + k
            yield Segment(t, t + 2, f"w{t:.0f} w{t + 1:.0f}", [Word(f"w{t:.0f}", t, t + 0.8, 0.9), Word(f"w{t + 1:.0f}", t + 1, t + 1.8, 0.9)])


def test_fresh_run_writes_every_segment(tmp_path):
    partial = tmp_path / "t.partial.jsonl"
    segs = transcribe_resumable(FakeTranscriber(), np.zeros(16000 * 10, np.float32), partial)
    assert [s.start for s in segs] == [0, 2, 4, 6, 8]
    assert len(partial.read_text().splitlines()) == 5


def test_resume_redoes_the_last_saved_segment_and_drops_torn_lines(tmp_path):
    partial = tmp_path / "t.partial.jsonl"
    lines = [json.dumps({"start": t, "end": t + 2, "text": "x", "words": [{"text": "x", "start": t, "end": t + 1, "probability": 1}]}) for t in (0, 2, 4)]
    partial.write_text("\n".join(lines) + "\n{\"start\": 6, \"end\"")  # torn by a crash
    fake = FakeTranscriber()
    progress = []
    segs = transcribe_resumable(fake, np.zeros(16000 * 10, np.float32), partial, progress=progress.append)
    assert fake.calls == [(4, None)]  # restarted at the start of the last good segment, no prompt
    assert [s.start for s in segs] == [0, 2, 4, 6, 8]
    assert progress[0] == 0.4 and progress[-1] == 1.0
    assert [json.loads(l)["start"] for l in partial.read_text().splitlines()] == [0, 2, 4, 6, 8]
