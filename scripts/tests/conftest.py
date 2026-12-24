import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import verify_and_export as ve  # noqa: E402


@pytest.fixture(scope="session")
def model():
    return ve.Model()


@pytest.fixture(scope="session")
def pin_model():
    return ve.Model({"ladder_variant": "bolted_pin_ladder"})
