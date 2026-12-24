-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/spawn.qc.
return {
    archetype = "mechanized_male", name = "tarbaby", display_name = "Tarbaby",
    nicknames = { "tarbaby" }, role = "rusher", selectable = false,
    stats = { health = 80 }, combat_style = "melee", attack = "melee", allow_pathfind = true,
    death_damage = 120,
    sounds = {
        sight = "sound/blob/sight1.opus", death = "sound/blob/death1.opus",
        impact = "sound/blob/hit1.opus", fall = "sound/blob/land1.opus",
    },
    attacks = {
        { kind = "leap", chain = "jump", forward = 600, up = 200, up_jitter = 150,
          bounce = 0.5, damage = 10, bonus = 10, impact_speed = 400,
          near_chance = 20, mid_chance = 5, cooldown_ms = 2000 },
    },
    chains = {
        stand = { first = 0, count = 1, ai = "stand", next = "stand" },
        walk = { first = 0, count = 25, turn_frames = 10, ai = "walk", next = "walk",
            distances = { 0,0,0,0,0,0,0,0,0,0, 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2 } },
        run = { first = 25, count = 25, turn_frames = 10, ai = "run", next = "run",
            distances = { 0,0,0,0,0,0,0,0,0,0, 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2 } },
        -- The fourth visit to fly4 executes jump5 immediately.
        jump = { first = 50, count = 21, ai = "none", next = "jump",
            poses = { 1,2,3,4,5,6, 7,8,9,10, 7,8,9,10, 7,8,9,10, 7,8,9 },
            overrides = { "face", "face", "face", "face" }, events = { [5] = "launch" } },
        death = { first = 60, count = 1, ai = "none", next = "hold" },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "stand", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "jump", iqm = "jump", fallback = "attack" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -16, -16, -24 }, maxs = { 16, 16, 40 } },
    },
}
