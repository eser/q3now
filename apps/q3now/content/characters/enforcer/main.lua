-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/enforcer.qc.
return {
    archetype = "mechanized_male", name = "enforcer", display_name = "Enforcer",
    nicknames = { "enforcer" }, role = "rusher", selectable = false,
    stats = { health = 80 }, combat_style = "ranged", attack = "ranged",
    allow_pathfind = true, drop_cells = 5,
    gib_below = -35, gib_head = "progs/h_mega.mdl",
    sounds = {
        -- The base map classname monster_enforcer uses the default sight call.
        sight = { "sound/enforcer/sight1.opus", "sound/enforcer/sight2.opus",
                  "sound/enforcer/sight3.opus", "sound/enforcer/sight4.opus" },
        idle = "sound/enforcer/idle1.opus", death = "sound/enforcer/death1.opus",
        pain = { "sound/enforcer/pain1.opus", "sound/enforcer/pain2.opus" },
        gib = "sound/player/udeath.opus",
        missile = "sound/enforcer/enfire.opus", impact = "sound/enforcer/enfstop.opus",
    },
    attacks = {
        { kind = "laser", chain = "shoot", damage = 15, forward = 600, fuse_ms = 5000,
          reach = 30, side = 8.5, height = 16, projectile = "progs/laser.mdl",
          melee_chance = 90, near_chance = 40, mid_chance = 10, cooldown_ms = 2000 },
    },
    chains = {
        stand = { first = 0, count = 7, ai = "stand", next = "stand" },
        walk = { first = 7, count = 16, ai = "walk", next = "walk",
            distances = { 2, 4, 4, 3, 1, 2, 2, 1, 2, 4, 4, 1, 2, 3, 4, 2 }, events = { "idle_chance" } },
        run = { first = 23, count = 8, ai = "run", next = "run",
            distances = { 18, 14, 7, 12, 14, 14, 7, 11 }, events = { "idle_chance" } },
        shoot = { first = 31, count = 14, ai = "face", next = "run",
            poses = { 1, 2, 3, 4, 5, 6, 7, 8, 5, 6, 7, 8, 9, 10 },
            overrides = { [6] = "none", [10] = "none" },
            events = { [6] = "laser", [10] = "laser", [14] = "check_refire" } },
        death = { first = 41, count = 14, ai = "forward", next = "hold",
            distances = { 0, 0, 0, 14, 2, 0, 0, 0, 3, 5, 5, 5 }, events = { [3] = "nonsolid" } },
        deathb = { first = 55, count = 11, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
        pain = { first = 66, count = 4, ai = "none", next = "run", weight = 20, cooldown_ms = 1000 },
        painb = { first = 70, count = 5, ai = "none", next = "run", weight = 20, cooldown_ms = 1000 },
        painc = { first = 75, count = 8, ai = "none", next = "run", weight = 30, cooldown_ms = 1000 },
        paind = { first = 83, count = 19, ai = "painforward", next = "run", weight = 30, cooldown_ms = 2000,
            overrides = { [16] = "pain", [17] = "pain" },
            distances = { 0, 0, 0, 2, 1, 0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 1, 1 } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "stand", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "shoot", iqm = "attack", fallback = "shoot" },
        { action = "pain", chain = "pain", iqm = "paina", fallback = "pain" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -16, -16, -24 }, maxs = { 16, 16, 40 } },
    },
}
