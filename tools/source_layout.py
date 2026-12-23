# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Print a stable target/source inventory for diffing path-only moves."""
import argparse
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def inventory(build):
    paths = subprocess.check_output([
        "git", "ls-files", "-z", "--cached", "--others", "--exclude-standard",
        "--", "src/engine", "apps", "resources", "tools/profile_imgui",
        "tools/shader_xlate", "tools/experiments/shader_xlate_spike",
        "tools/legacy/stringify.c",
    ], cwd=ROOT).decode().split("\0")
    for path in paths:
        if path and (ROOT / path).is_file():
            yield "tree", path

    commands = json.loads((build / "compile_commands.json").read_text())
    if not commands:
        raise ValueError("empty compile database")
    for command in commands:
        output = Path(command["output"]).as_posix()
        target = re.search(r"(?:^|/)CMakeFiles/([^/]+)\.dir/", output)
        if not target:
            raise ValueError(f"unknown target for {output}")
        source = (Path(command["directory"]) / command["file"]).resolve()
        try:
            path = source.relative_to(build)
        except ValueError:
            name = source.relative_to(ROOT).as_posix()
        else:
            name = "$BUILD/" + path.as_posix()
        yield "native/" + target[1], name

    for target in ("gamecl_wasm", "gamesv_wasm"):
        directory = build / "wasm-obj" / target
        objects = (directory / "objects.rsp").read_text().splitlines()
        if not objects:
            raise ValueError(f"empty {target} response file")
        for obj in objects:
            path = Path(obj.strip('"')).relative_to(directory).with_suffix("")
            if not (ROOT / path).is_file():
                raise ValueError(f"missing {target} source {path}")
            yield "wasm/" + target, path.as_posix()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build", nargs="?", type=Path, default=ROOT / "build")
    args = parser.parse_args()
    for owner, path in sorted(inventory(args.build.resolve())):
        print(owner, path, sep="\t")
