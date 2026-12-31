"""Check that the wheel carries assistant.json and that it equals docs/assistant/functions.json."""

from __future__ import annotations

import importlib.resources
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class AssistantFile(unittest.TestCase):
    """The data file of the package."""

    def test_package_copy_equals_the_document_copy(self) -> None:
        """The package file is the same bytes as docs/assistant/functions.json."""
        packaged = importlib.resources.files("pyrmathnumconv").joinpath("assistant.json")
        data = packaged.read_bytes()
        assert data == (ROOT / "docs/assistant/functions.json").read_bytes()
        assert json.loads(data)["library"] == "pyrmathnumconv"


if __name__ == "__main__":
    unittest.main()
