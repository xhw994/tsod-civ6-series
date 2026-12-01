#!/usr/bin/env python3
"""Locate this repo, the source library, and the civ6-modding suite.

Machine paths come from the Steam install. See docs/local-resources.md.
Windows reads HKCU\\Software\\Valve\\Steam SteamPath. Set STEAM_DIR only when
that key is missing. CIV6_GAME_DIR still overrides the discovered game folder.
"""
from __future__ import annotations

import os
import re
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


def home() -> Path:
    raw = os.environ.get("HOME") or os.environ.get("USERPROFILE")
    if raw:
        return Path(raw)
    return Path.home()


def user() -> str:
    return os.environ.get("USER") or os.environ.get("USERNAME") or home().name


def workspace() -> Path:
    raw = os.environ.get("TSOD_WORKSPACE")
    if raw:
        return Path(raw)
    under_documents = home() / "Documents" / "Workspace"
    if under_documents.is_dir():
        return under_documents
    return home() / "Workspace"


def _env_path(name: str) -> Path | None:
    raw = os.environ.get(name)
    return Path(raw) if raw else None


CIV6_APPID = "289070"
SDK_APPID = "404350"
SDK_ASSETS_APPID = "597260"
BLENDER_APPID = "365670"


def _as_steam_root(path: Path) -> Path | None:
    if (path / "steamapps").is_dir():
        return path
    if path.name.lower() == "steamapps" and (path / "libraryfolders.vdf").is_file():
        return path.parent
    return None


def _steam_from_registry() -> Path | None:
    try:
        import winreg
    except ImportError:
        return None
    keys = (
        (winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
        (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath"),
        (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Valve\Steam", "InstallPath"),
    )
    for hive, key, value in keys:
        try:
            with winreg.OpenKey(hive, key) as handle:
                raw, _ = winreg.QueryValueEx(handle, value)
        except OSError:
            continue
        found = _as_steam_root(Path(str(raw)))
        if found is not None:
            return found
    return None


def steam_dir() -> Path:
    raw = os.environ.get("STEAM_DIR")
    if raw:
        found = _as_steam_root(Path(raw))
        if found is None:
            sys.exit(f"paths: STEAM_DIR is not a Steam install: {raw}")
        return found
    found = _steam_from_registry()
    if found is not None:
        return found
    for cand in (
        home() / ".steam" / "steam",
        home() / ".steam" / "root",
        home() / ".local" / "share" / "Steam",
    ):
        found = _as_steam_root(cand)
        if found is not None:
            return found
    sys.exit("paths: Steam not found; set STEAM_DIR to the install that contains steamapps")


def _library_roots() -> list[Path]:
    steam = steam_dir()
    roots = [steam]
    seen = {str(steam).lower()}
    vdf = steam / "steamapps" / "libraryfolders.vdf"
    if not vdf.is_file():
        return roots
    text = vdf.read_text(encoding="utf-8", errors="replace")
    for match in re.finditer(r'"path"\s+"([^"]+)"', text):
        path = Path(match.group(1).replace("\\\\", "\\"))
        key = str(path).lower()
        if key in seen or not (path / "steamapps").is_dir():
            continue
        seen.add(key)
        roots.append(path)
    return roots


def _manifest_dir(appid: str) -> Path | None:
    for root in _library_roots():
        manifest = root / "steamapps" / f"appmanifest_{appid}.acf"
        if not manifest.is_file():
            continue
        text = manifest.read_text(encoding="utf-8", errors="replace")
        match = re.search(r'"installdir"\s+"([^"]+)"', text)
        if match is None:
            continue
        path = root / "steamapps" / "common" / match.group(1)
        if path.is_dir():
            return path
    return None


def _library_of(appid: str) -> Path | None:
    for root in _library_roots():
        manifest = root / "steamapps" / f"appmanifest_{appid}.acf"
        if manifest.is_file():
            return root
    return None


def civ6_game_dir() -> Path:
    found = _env_path("CIV6_GAME_DIR")
    if found is not None:
        return found
    found = _manifest_dir(CIV6_APPID)
    if found is None:
        sys.exit("paths: Civilization VI (app 289070) not in the Steam libraries; set STEAM_DIR")
    return found


def civ6_sdk_dir() -> Path:
    found = _env_path("CIV6_SDK_DIR")
    if found is not None:
        return found
    found = _manifest_dir(SDK_APPID)
    if found is None:
        sys.exit("paths: Civilization VI SDK (app 404350) not in the Steam libraries")
    return found


def civ6_sdk_assets() -> Path:
    found = _env_path("CIV6_SDK_ASSETS")
    if found is not None:
        return found
    found = _manifest_dir(SDK_ASSETS_APPID)
    if found is None:
        sys.exit("paths: Civilization VI SDK Assets (app 597260) not in the Steam libraries")
    return found


def civ6_workshop_dir() -> Path:
    found = _env_path("CIV6_WORKSHOP_DIR")
    if found is not None:
        return found
    root = _library_of(CIV6_APPID)
    if root is None:
        root = civ6_game_dir().parent.parent.parent
    return root / "steamapps" / "workshop" / "content" / CIV6_APPID


def civ6_user_dir() -> Path:
    found = _env_path("CIV6_USER_DIR")
    if found is not None:
        return found
    return home() / "Documents" / "My Games" / "Sid Meier's Civilization VI"


def blender() -> Path:
    found = _env_path("BLENDER")
    if found is not None:
        return found
    install = _manifest_dir(BLENDER_APPID)
    if install is None:
        sys.exit("paths: Blender (app 365670) not in the Steam libraries; set BLENDER")
    return install / "blender.exe"


def windir() -> Path:
    raw = os.environ.get("WINDIR") or os.environ.get("SystemRoot")
    if not raw:
        sys.exit("paths: set WINDIR")
    return Path(raw)


def win_font(name: str) -> str:
    return str(windir() / "Fonts" / name)


def csc() -> Path:
    return windir() / "Microsoft.NET" / "Framework64" / "v4.0.30319" / "csc.exe"


if __name__ == "__main__":
    print(f"repo      {repo_root()}")
    print(f"library   {library()}")
    print(f"suite     {suite()}")
    print(f"home      {home()}")
    print(f"user      {user()}")
    print(f"workspace {workspace()}")
    print(f"steam     {steam_dir()}")
    print(f"game      {civ6_game_dir()}")
    print(f"sdk       {civ6_sdk_dir()}")
    print(f"assets    {civ6_sdk_assets()}")
    print(f"workshop  {civ6_workshop_dir()}")
    print(f"blender   {blender()}")
    for mod in mods():
        print(f"mod       {mod.name}")
