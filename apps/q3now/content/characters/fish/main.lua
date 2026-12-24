-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/rotfish.qc.
return {
    archetype = "mechanized_male",
    name = "fish", display_name = "Rotfish", nicknames = { "fish", "rotfish" },
    role = "rusher", selectable = false, can_activate = false,
    stats = { health = 25 },
    movement = "swim", attack = "melee", combat_style = "melee", allow_pathfind = false,
    pain_chance = 100,
    sounds = {
        sight = "sound/fish/idle.opus", idle = "sound/fish/idle.opus",
        attack = "sound/fish/bite.opus", death = "sound/fish/death.opus",
    },
    attacks = {
        { kind = "bite", chain = "bite", range = 60, damage = 3, rolls = 2 },
    },
    chains = {
        bite = { first = 0, count = 18, ai = "charge", next = "run",
            distances = { 10, 10, 0, 10, 10, 10, 10, 10, 0, 10, 10, 10, 10, 10, 0, 10, 10, 10 },
            overrides = { [3] = "none", [9] = "none", [15] = "none" },
            events = { [3] = "bite", [9] = "bite", [15] = "bite" } },
        death = { first = 18, count = 21, ai = "none", next = "hold", events = { [2] = "nonsolid" } },
        stand = { first = 39, count = 18, ai = "stand", next = "stand" },
        walk = { first = 39, count = 18, ai = "walk", next = "walk",
            distances = { 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8 } },
        run = { first = 39, count = 18, stride = 2, ai = "run", next = "run",
            distances = { 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0, 12, 0 },
            events = { "swim_idle" } },
        pain = { first = 57, count = 9, ai = "pain", next = "run",
            distances = { 0, 6, 6, 6, 6, 6, 6, 6, 6 } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "swim", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "swim", fallback = "walk" },
        { action = "run", chain = "run", iqm = "swim", fallback = "run" },
        { action = "attack", chain = "bite", iqm = "attack", fallback = "bite" },
        { action = "pain", chain = "pain", iqm = "pain", fallback = "idle" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -16, -16, -24 }, maxs = { 16, 16, 24 } },
    },
}
