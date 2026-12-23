# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

"""Validate consumer identifiers before passing them to Make."""
import json
import re
import sys
from pathlib import Path

engine = Path(__file__).resolve().parents[2]
root = Path(sys.argv[1])
manifest = json.loads((root / "wired.json").read_text())


def identifiers(kind):
    ids = manifest[kind + "s"]
    if not isinstance(ids, list) or not ids or len(set(ids)) != len(ids):
        sys.exit(f"Expected unique {kind} IDs")
    for name in ids:
        if (not re.fullmatch(r"[a-z][a-z0-9_-]{0,31}", name)
                or name in {"wired", "shell", "all", "distros", "game"}
                or (engine / (kind + "s") / name).exists()):
            sys.exit(f"Invalid or reserved {kind} ID {name!r}")
        folder = root / (kind + "s") / name
        if kind == "app":
            app = json.loads((folder / "app.json").read_text())
            if app["id"] != name or app["runtime"] != "lua-canvas-v1":
                sys.exit(f"Invalid canvas descriptor for {name}")
        elif not (folder / "Makefile").is_file():
            sys.exit(f"Missing distribution rules for {name}")
    default = manifest.get("default" + kind.title(), ids[0])
    if default not in ids:
        sys.exit(f"Unknown default {kind}")
    return [kind + "/" + name for name in [default] + [i for i in ids if i != default]]


print(*identifiers("app"), *identifiers("distro"))
