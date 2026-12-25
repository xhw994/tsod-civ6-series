"""Compares what the Lua scripts of a revision and of the work tree do, engine call by engine call, under the tests of that revision.

    python tests/trace/compare.py <git revision> [part of a test file name]

For a rewrite that must not change behavior. The tests, documents and SQL of the revision run twice: once with its own Scripts, UI and Lib, once with those
of the work tree. Every stub call that changes something (properties, units, modifiers, notifications, controls, print) is recorded with its arguments.
DIFF: other calls. ORDER: the same calls in another order; ledger_ui iterates with pairs and shows it even between two runs of one version.
A test that reads the source text of a script shows as DIFF without a change of behavior. The stub engine is the one of the work tree.
"""
import collections
import difflib
import io
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

MOD = Path(__file__).resolve().parents[2]
SCRIPT_DIRS = ("Scripts", "UI", "Lib")
OLD_INCLUDE, NEW_INCLUDE = "include = function() end", "include = Stub.include"


def assemble(archive, root):
    shutil.rmtree(root, ignore_errors=True)
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        tar.extractall(root, filter="data")
    shutil.copy(MOD / "tests/stub_engine.lua", root / "tests/stub_engine.lua")
    for path in (root / "tests").glob("*_tests.lua"):
        path.write_text(path.read_text(encoding="utf8").replace(OLD_INCLUDE, NEW_INCLUDE), encoding="utf8", newline="")


def trace(root, name_filter):
    out = root.parent / "trace.txt"
    run = subprocess.run(["luajit", "-joff", str(MOD / "tests/trace/trace.lua"), root.as_posix(), out.as_posix(), *name_filter],
                         capture_output=True, text=True, encoding="utf8", errors="replace")
    if run.returncode:
        sys.exit(run.stdout[-800:] + run.stderr[-800:])
    tests, current = collections.OrderedDict(), None
    for line in out.read_text(encoding="utf8", errors="replace").splitlines():
        if line.startswith("## "):
            current = tests.setdefault(line[3:], [])
        else:
            current.append(line)
    return tests


def main():
    revision, name_filter = sys.argv[1], sys.argv[2:3]
    archive = subprocess.run(["git", "archive", "--format=tar", revision, "src", "tests", "docs"], cwd=MOD, capture_output=True, check=True).stdout
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) / "root"          # one path for both versions, because error texts carry it
        assemble(archive, root)
        old = trace(root, name_filter)
        assemble(archive, root)
        for name in SCRIPT_DIRS:
            shutil.rmtree(root / "src" / name, ignore_errors=True)
            shutil.copytree(MOD / "src" / name, root / "src" / name)
        new = trace(root, name_filter)
    counts = collections.Counter()
    for name, calls in old.items():
        other = new.get(name, [])
        kind = "same" if calls == other else "ORDER" if sorted(calls) == sorted(other) else "DIFF"
        counts[kind] += 1
        if kind != "same":
            print(f"[{kind}] {name}")
            changes = [x for x in difflib.unified_diff(calls, other, lineterm="", n=0) if not x.startswith(("---", "+++", "@@"))]
            print("\n".join("     " + x[:230] for x in changes[:8]))
    print(f"{len(old)} tests, {sum(map(len, old.values()))} calls; identical {counts['same']}, other order {counts['ORDER']}, different {counts['DIFF']}")
    return 1 if counts["DIFF"] else 0


if __name__ == "__main__":
    sys.exit(main())
