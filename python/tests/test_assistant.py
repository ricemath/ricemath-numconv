"""Check that the wheel carries assistant.json and that it equals docs/assistant/functions.json."""

import importlib.resources
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_package_copy_equals_the_document_copy() -> None:
    """The package file is the same bytes as docs/assistant/functions.json."""
    packaged = importlib.resources.files("pyrmathnumconv").joinpath("assistant.json")
    data = packaged.read_bytes()
    assert data == (ROOT / "docs/assistant/functions.json").read_bytes()
    assert json.loads(data)["library"] == "pyrmathnumconv"
