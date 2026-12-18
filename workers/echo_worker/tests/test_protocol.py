import json

import pytest

from echo_worker.protocol import ErrorCode, WorkerError, decode, encode


def test_encode_is_one_line_utf8_and_nan_safe():
    data = encode({"id": "a", "result": {"text": "naïve\nline", "x": float("nan"), "y": [float("inf"), 1.5]}})
    assert data.endswith(b"\n") and data.count(b"\n") == 1
    msg = json.loads(data)
    assert msg["result"] == {"text": "naïve\nline", "x": None, "y": [None, 1.5]}


@pytest.mark.parametrize("line", [b"not json", b"[1,2]", b'{"id":1}', b'{"method":"x","params":[]}'])
def test_decode_rejects_bad_messages(line):
    with pytest.raises(WorkerError) as e:
        decode(line)
    assert e.value.code == ErrorCode.BAD_REQUEST


def test_decode_defaults_params():
    assert decode(b'{"id":"1","method":"ping"}')["params"] == {}
    assert decode('{"id":"1","method":"ping","params":null}')["params"] == {}
