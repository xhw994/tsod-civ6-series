#!/usr/bin/env python3
"""Locate this repo, the source library, and the civ6-modding suite.

Game, SDK, and Blender paths stay in docs/local-resources.md. They differ by machine.
"""
from __future__ import annotations

import os
import sys
from pathlib import Path


def repo_root() -> Path:
    here = Path(__file__).resolve()
    for parent in here.parents:
        if (parent / "AGENTS.md").is_file() and (parent / "mods").is_dir():
            return parent
        if (parent / "skills" / "tsod-civ6-series" / "SKILL.md").is_file():
            return parent
    sys.exit("paths: series repo root not found")


def mods() -> list[Path]:
    root = repo_root() / "mods"
    if not root.is_dir():
        return []
    return sorted(p for p in root.iterdir() if p.is_dir() and not p.name.startswith("."))


def _is_library(path: Path) -> bool:
    return path.is_dir() and (path / "小说").is_dir()


def library() -> Path:
    env = os.environ.get("TSOD_LIBRARY")
    if env:
        path = Path(env)
        if _is_library(path):
            return path
        sys.exit(f"paths: TSOD_LIBRARY is not a library: {path}")
    root = repo_root()
    local = root / "library"
    if _is_library(local):
        return local
    for parent in (root, *root.parents):
        for cand in (
            parent / "library",
            parent / "Civ6 modding" / "library",
            parent / "Civ6 modding" / "黎明之剑-素材",
            parent / "黎明之剑-素材",
        ):
            if _is_library(cand):
                return cand
    sys.exit("paths: library not found; set TSOD_LIBRARY or place it at library/")


def _is_suite(path: Path) -> bool:
    return (path / "scripts" / "make" / "build_mod.py").is_file()


def suite() -> Path:
    env = os.environ.get("CIV6_MODDING")
    if env:
        path = Path(env)
        if _is_suite(path):
            return path
        sys.exit(f"paths: CIV6_MODDING is not the suite: {path}")
    root = repo_root()
    vendored = root / "vendor" / "civ6-modding-suite"
    if _is_suite(vendored):
        return vendored
    for parent in (root, *root.parents):
        for cand in (
            parent / "Civ6 modding" / "civ6-modding-suite",
            parent / "civ6-modding-suite",
        ):
            if _is_suite(cand):
                return cand
    sys.exit("paths: civ6-modding-suite not found; set CIV6_MODDING")


if __name__ == "__main__":
    print(f"repo    {repo_root()}")
    print(f"library {library()}")
    print(f"suite   {suite()}")
    for mod in mods():
        print(f"mod     {mod.name}")
