# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Cook shared q3now content in an isolated two-archive Wired filesystem."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ARENAS = ("arena1", "arena6", "arena7", "arena9", "arena13", "arena17",
          "arenam3", "arenat2", "arenat4", "arenat7",
          *(f"arenax{i}" for i in range(1, 13)))
CAMPAIGN = ("start", *(f"e1m{i}" for i in range(1, 9)))
MAPS = [f"maps/{name}.bsp" for name in ARENAS + CAMPAIGN]


def fingerprint(stamp, free, compiler):
    digest = hashlib.sha256()
    for path in (free, compiler):
        if not path.is_file():
            raise SystemExit(f"Missing build input {path}. Set Q3NOW_FREE_PACK and Q3NOW_MATERIAL_COOK.")
        with path.open("rb") as stream:
            for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                digest.update(chunk)
    value = digest.hexdigest()
    if not stamp.exists() or stamp.read_text() != value:
        stamp.parent.mkdir(parents=True, exist_ok=True)
        stamp.write_text(value)


def check_content(tool, pack):
    listing = subprocess.check_output([tool, "l", pack], text=True)
    paths = {line.split()[0].lower() for line in listing.splitlines() if line.strip()}
    worlds = {path for path in paths if path.startswith("maps/") and path.endswith(".bsp")}
    worlds.discard("maps/b_explob.bsp")  # Explosive brush model
    if worlds != set(MAPS):
        raise ValueError(f"Unexpected free map inventory in {pack}, check {sorted(worlds ^ set(MAPS))}")
    if any(path.startswith("materials/cooked/") for path in paths):
        raise ValueError(f"Prebuilt catalogs in {pack}")


def package(tool, free, compiler, stage, output):
    cooked = stage / "materials/cooked"
    if cooked.exists():
        raise ValueError(f"Prebuilt catalogs in {stage}")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        root = Path(tmp)
        base = (root / "Contents/Resources" if sys.platform == "darwin" else root) / "base"
        base.mkdir(parents=True)
        snapshot = base / "pax01.sw3z"
        shutil.copyfile(free, snapshot)
        check_content(tool, snapshot)
        archive = [tool, "a", "-x", "**/.DS_Store", "-x", ".DS_Store"]
        subprocess.run([*archive, base / output.name, stage], check=True, stdout=subprocess.DEVNULL)
        home = root / "home"
        home.mkdir()
        cooked.mkdir(parents=True)
        env = dict(os.environ, HOME=str(home), USERPROFILE=str(home), XDG_DATA_HOME=str(home),
                   WIRED_FS_INSTALLPATH=str(root), WIRED_FS_HOMEPATH=str(home))
        subprocess.run([compiler, cooked, *MAPS], check=True, cwd=root, env=env)
        for ext in ("wrmatref", "wrmatpkg"):
            if len(list(cooked.glob(f"*.{ext}"))) != len(MAPS):
                raise ValueError(f"Incomplete {ext} set in {cooked}")
        result = root / output.name
        subprocess.run([*archive, result, stage], check=True)
        result.replace(output)


if __name__ == "__main__":
    action, *args = sys.argv[1:]
    {"fingerprint": fingerprint, "package": package}[action](*(Path(p).resolve() for p in args))
