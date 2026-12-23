# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Read the game and lighting registries without linking game code into Wired."""
import json
import math
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAME = ROOT / "apps/q3now/src/gamesv"
FIELD = re.compile(r'^\s*(FIELD|VOLUME_FIELD|LIGHT_FIELD)\(\s*(\d+)u,\s*"(\w+)",'
                   r'\s*[\w.]+,\s*WIRED_METADATA_(\w+),\s*"([^"]*)"\s*\)', re.M)


def metadata():
    fields = {}
    for path in (GAME / "g_entity_metadata.c", ROOT / "src/engine/render/frontend/render_lighting_metadata.c"):
        text = path.read_text()
        rows = FIELD.findall(text)
        if not rows or len(rows) != len(re.findall(r'^\s*(?:FIELD|VOLUME_FIELD|LIGHT_FIELD)\(', text, re.M)):
            raise ValueError(f"Unsupported metadata declaration in {path}")
        for macro, number, key, kind, default in rows:
            group = {"FIELD": "*", "VOLUME_FIELD": "wired_probe_volume", "LIGHT_FIELD": "light"}[macro]
            fields[key] = dict(id=int(number), type=kind, default=default, owner=group)
    # Compiler keys that are consumed before game entity dispatch.
    for key, kind, owner in (("light", "FLOAT", "light"), ("_color", "VEC3", "light"),
                             ("gridsize", "VEC3", "worldspawn"), ("music", "STRING", "worldspawn")):
        fields.setdefault(key, dict(type=kind, default="", owner=owner))
    spawn = (GAME / "entities/g_spawn.c").read_text().split("spawns[] = {")[1].split("};")[0]
    names = set(re.findall(r'^\s*\{\s*"(\w+)"\s*,\s*SP_', spawn, re.M))
    items = (GAME / "bg_misc.c").read_text().split("bg_itemlist[]")[1].split("};")[0]
    names.update(re.findall(r'^\s*\{\s*"(\w+)"\s*,', items, re.M))
    names.update(("worldspawn", "wired_probe_volume"))
    return dict(fields=fields, entities=sorted(names))


def profile(schema, directory):
    config = dict(version=9, name="Wired q3now", fileformats=[dict(format="Quake3 (legacy)")],
                  filesystem=dict(searchpath="base", packageformat=dict(extension=".pk3", format="zip")),
                  materials=dict(root="textures", extensions=[".tga", ".png", ".jpg", ".jpeg"],
                                 shaderSearchPath="scripts"),
                  entities=dict(definitions=["wired.fgd"], defaultcolor="0.6 0.7 0.8 1.0"))
    fgd = []
    docs = ["# Entity fields", "", "| Key | Owner | Type | Default |", "|---|---|---|---|"]
    for key, f in schema["fields"].items():
        docs.append(f"| {key} | {f['owner']} | {f['type']} | {f['default']} |")
    for name in schema["entities"]:
        solid = name == "worldspawn" or (name.startswith(("func_", "trigger_")) and name not in ("func_timer", "trigger_always"))
        tag = "SolidClass" if solid else "PointClass size(-8 -8 -8, 8 8 8)"
        fgd.append(f'@{tag} = {name} : "{name}"\n[')
        for key, f in schema["fields"].items():
            if key == "classname" or f["owner"] not in ("*", name):
                continue
            kind = "integer" if f["type"] == "INT" else "string"
            fgd.append(f'  {key}({kind}) : "{key} ({f["type"]})"')
        fgd.append("]\n")
    directory.mkdir(parents=True, exist_ok=True)
    for name, data in (("GameConfig.cfg", json.dumps(config, indent=2)),
                       ("wired.fgd", "\n".join(fgd)), ("properties.md", "\n".join(docs))):
        (directory / name).write_bytes((data + "\n").encode())


class Diagnostic(ValueError):
    def __init__(self, line, category, message):
        self.line, self.category = line, category
        super().__init__(message)


def numeric(kind, value):
    if kind == "STRING":
        return True
    if kind == "INT":
        return bool(re.fullmatch(r"[+-]?[0-9]{1,10}", value)) and -2**31 <= int(value) < 2**31
    values = value.split()
    return len(values) == (3 if kind == "VEC3" else 1) and all(
        re.fullmatch(r"[+-]?(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[Ee][+-]?[0-9]+)?", v)
        and math.isfinite(float(v)) and abs(float(v)) <= 3.40282347e38 for v in values)


def parse(source, schema, materials):
    entities, depth, faces = [], 0, 0
    for line, raw in enumerate(source.splitlines(), 1):
        text = raw.strip()
        if not text or text.startswith("//"):
            continue
        if text == "{" and depth < 2:
            if depth == 0:
                start, properties, locations = line, {}, {}
            else:
                faces = 0
            depth += 1
        elif text == "}" and depth:
            depth -= 1
            if depth:
                if faces < 4:
                    raise Diagnostic(line, "brush", "Brush needs at least four planes")
                continue
            name = properties.get("classname")
            if name not in schema["entities"] or (name == "worldspawn") != (not entities):
                raise Diagnostic(locations.get("classname", start), "entity", f"Invalid classname or world order {name}")
            for k, v in properties.items():
                if name == "worldspawn" and k in ("_tb_textures", "_tb_mod", "_tb_def", "_tb_face_format"):
                    continue
                f = schema["fields"].get(k)
                if not f or f["owner"] not in ("*", name) or not numeric(f["type"], v):
                    raise Diagnostic(locations[k], "property", f"Invalid {name}.{k} = {v}")
            entities.append(dict(line=start, properties=properties))
        elif depth == 1 and (pair := re.fullmatch(r'"([^"]+)"\s+"([^"]*)"\s*(?://.*)?', text)):
            key, value = pair.groups()
            if key in properties:
                raise Diagnostic(line, "property", f"Duplicate {key}")
            properties[key], locations[key] = value, line
        elif depth == 2 and (plane := re.fullmatch(r'\(\s*([^()]+)\)\s*\(\s*([^()]+)\)\s*\(\s*([^()]+)\)\s+(\S+)\s+(.+)', text)):
            a, b, c, shader, rest = plane.groups()
            args = rest.split("//")[0].split()
            if len(args) not in (5, 8) or not all(numeric("VEC3", p) for p in (a,b,c)) or not all(
                    numeric("FLOAT" if i < 5 else "INT", x) for i, x in enumerate(args)):
                raise Diagnostic(line, "brush", "Invalid legacy plane or texture projection")
            if shader not in materials:
                raise Diagnostic(line, "material", f"Unknown texture {shader}")
            faces += 1
        else:
            raise Diagnostic(line, "syntax", "Expected Quake3 legacy entity, property or plane")
    if depth or not entities:
        raise Diagnostic(len(source.splitlines()) or 1, "syntax", "Empty or unterminated map")
    return entities
