-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/vore.qc.
return {
    archetype = "mechanized_male", name = "shalrath", display_name = "Shalrath",
    nicknames = { "shalrath" }, role = "rusher", selectable = false,
    stats = { health = 400 }, combat_style = "ranged", attack = "ranged",
    allow_pathfind = true, gib_below = -90, gib_head = "progs/h_shal.mdl",
    sounds = {
        sight = "sound/shalrath/sight.opus", idle = "sound/shalrath/idle.opus",
        pain = "sound/shalrath/pain.opus", death = "sound/shalrath/death.opus",
        gib = "sound/player/udeath.opus", attack = "sound/shalrath/attack.opus",
        missile = "sound/shalrath/attack2.opus", impact = "sound/weapons/r_exp3.opus",
    },
    attacks = {
        { kind = "homing", chain = "attack", projectile = "progs/v_spike.mdl",
          damage = 40, zombie_damage = 110, forward = 400, height = 10, homing_speed = 250,
          delay_per_unit = 2, min_delay_ms = 100, turn_ms = 200, spin = 300,
          melee_chance = 90, near_chance = 40, mid_chance = 10, cooldown_ms = 2000 },
    },
    chains = {
        stand = { first = 23, count = 1, ai = "stand", next = "stand" },
        -- walk1 is the idle pose. Both moving loops begin on walk2.
        walk = { first = 23, count = 12, start_pose = 2, ai = "walk", next = "walk",
            distances = { 5, 6, 4, 0, 0, 0, 0, 5, 6, 5, 0, 4 }, events = { [2] = "idle_chance" } },
        run = { first = 23, count = 12, start_pose = 2, ai = "run", next = "run",
            distances = { 5, 6, 4, 0, 0, 0, 0, 5, 6, 5, 0, 4 }, events = { [2] = "idle_chance" } },
        attack = { first = 0, count = 11, ai = "face", next = "run",
            overrides = { [9] = "none", [11] = "none" }, events = { "windup", [9] = "homing" } },
        pain = { first = 11, count = 5, ai = "none", next = "run", weight = 100, cooldown_ms = 3000 },
        death = { first = 16, count = 7, ai = "none", next = "hold", events = { "nonsolid" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "stand", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "attack", iqm = "attack", fallback = "shoot" },
        { action = "pain", chain = "pain", iqm = "pain", fallback = "pain" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -32, -32, -24 }, maxs = { 32, 32, 48 } },
    },
}
