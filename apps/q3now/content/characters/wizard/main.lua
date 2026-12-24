-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec/monsters/scrag.qc.
return {
    archetype    = "mechanized_male",
    name         = "wizard",
    display_name = "Scrag",
    nicknames    = { "wizard", "scrag" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 35, aggression = 65, discipline = 55,
        loyalty = 45, curiosity = 80, stability = 50, variation = 20,
    },
    stats = { health = 80 },
    combat_style = "ranged",
    allow_pathfind = false,

    movement = "fly", attack = "ranged",
    gib_below = -40, gib_piece = 2, gib_head = "progs/h_wizard.mdl",
    pain_damage = 70, pain_chance = 100,
    sounds = {
        idle = { "sound/wizard/widle1.opus", "sound/wizard/widle2.opus" },
        sight = "sound/wizard/wsight.opus", pain = "sound/wizard/wpain.opus",
        death = "sound/wizard/wdeath.opus", gib = "sound/player/udeath.opus",
        missile = "sound/wizard/wattack.opus", impact = "sound/wizard/hit.opus",
    },
    attacks = {
        { kind = "fast", chain = "magatt", damage = 9, forward = 600, projectile = "progs/w_spike.mdl",
          side = 14, height = 30, reach = 14, spread = 13, left_ms = 300, right_ms = 800,
          melee_chance = 90, near_chance = 60, mid_chance = 20, cooldown_ms = 2000 },
    },
    chains = {
        -- Only the first eight hover poses are used in the base game.
        stand = { first = 0, count = 8, ai = "stand", next = "stand" },
        walk = { first = 0, count = 8, ai = "walk", next = "walk",
            distances = { 8, 8, 8, 8, 8, 8, 8, 8 }, events = { "fly_idle" } },
        run = { first = 15, count = 14, ai = "run", next = "run",
            distances = { 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16 }, events = { "fly_idle" } },
        magatt = { first = 29, count = 10, ai = "face", next = "run",
            poses = { 1, 2, 3, 4, 5, 6, 5, 4, 3, 2 }, events = { "fast", [10] = "recover" } },
        pain = { first = 42, count = 4, ai = "none", next = "run" },
        death = { first = 46, count = 8, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "hover", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "hover", fallback = "walk" },
        { action = "run", chain = "run", iqm = "fly", fallback = "run" },
        { action = "attack", chain = "magatt", iqm = "magatt", fallback = "attack" },
    },

    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        bbox  = {
            mins = { -16, -16, -24 },
            maxs = {  16,  16,  40 },
        },
    },
}
