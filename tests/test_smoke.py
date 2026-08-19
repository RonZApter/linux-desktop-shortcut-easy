#!/usr/bin/env python3
"""Basic tests that do not require a display server."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import dsm
import meta


def test_identity() -> None:
    assert meta.APP_NAME == "Desktop Shortcut Manager"
    assert meta.VERSION == "1.0.2"
    assert meta.DEVELOPER == "Apter"
    assert meta.APP_ID.startswith("io.github.")
    assert " " not in meta.PACKAGE_NAME


def test_desktop_dir() -> None:
    path = dsm.desktop_dir()
    assert path.is_dir()
    assert path.is_absolute()


def test_safe_filename() -> None:
    assert ":" not in dsm._safe_filename("A:B/C")
    assert dsm._safe_filename("  ") == "Shortcut"


def test_normalize_exec() -> None:
    assert dsm._normalize_exec("firefox %u") == "firefox"


def main() -> int:
    test_identity()
    test_desktop_dir()
    test_safe_filename()
    test_normalize_exec()
    print("PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
