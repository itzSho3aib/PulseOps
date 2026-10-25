import pytest

from app.ai.gemini_client import parse_json_object
from app.core.exceptions import AiUnavailableError


class TestParseJsonObject:
    def test_plain_json(self):
        assert parse_json_object('{"a": 1}') == {"a": 1}

    def test_fenced_json(self):
        text = 'Here you go:\n```json\n{"emergency": true, "confidence": 0.9}\n```\nDone.'
        assert parse_json_object(text)["confidence"] == 0.9

    def test_json_with_surrounding_text(self):
        text = 'Sure! {"answer": 42} hope that helps'
        assert parse_json_object(text) == {"answer": 42}

    def test_nested_json(self):
        text = '{"outer": {"inner": [1, 2, 3]}}'
        assert parse_json_object(text)["outer"]["inner"] == [1, 2, 3]

    def test_garbage_raises_unavailable(self):
        with pytest.raises(AiUnavailableError):
            parse_json_object("this is not json at all")

    def test_json_array_is_rejected(self):
        with pytest.raises(AiUnavailableError):
            parse_json_object("[1, 2, 3]")

    def test_truncated_json_raises(self):
        with pytest.raises(AiUnavailableError):
            parse_json_object('{"a": 1, "b": ')
