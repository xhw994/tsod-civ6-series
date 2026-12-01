#!/usr/bin/env python3
"""Check that library files marked used_by in catalogue.csv are still on disk.

Those rows are the art masters a released (or current) mod was built from.
The pictures stay out of Git. This script only checks the tracked catalogue
against the local library folder.
"""
from __future__ import annotations

import argparse
import csv
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import paths  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--allow-missing-library", action="store_true",
                    help="exit 0 when library/ has not been copied onto this machine")
    args = ap.parse_args()
    try:
        lib = paths.library()
    except SystemExit as exc:
        print(exc)
        return 0 if args.allow_missing_library else 2

    catalogue = lib / "catalogue.csv"
    if not catalogue.is_file():
        print(f"check_release_sources: no {catalogue}")
        return 2

    missing: list[str] = []
    used = 0
    with catalogue.open(encoding="utf-8-sig", newline="") as fh:
        for row in csv.DictReader(fh):
            if not (row.get("used_by") or "").strip():
                continue
            used += 1
            rel = (row.get("path") or "").replace("\\", "/")
            for prefix in ("黎明之剑-素材/", "library/"):
                if rel.startswith(prefix):
                    rel = rel[len(prefix):]
                    break
            if not (lib / rel).is_file():
                missing.append(rel)

    print(f"{used} release masters listed, {len(missing)} missing under {lib}")
    for rel in missing:
        print(f"  missing {rel}")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
