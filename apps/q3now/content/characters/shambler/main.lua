-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec/monsters/shambler.qc.
return {
    archetype    = "mechanized_male",
    name         = "shambler",
    display_name = "Shambler",
    nicknames    = { "shambler", "sham" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 90, aggression = 75, discipline = 60,
        loyalty = 40, curiosity = 45, stability = 80, variation = 10,
    },
    stats = { health = 600 },
    combat_style = "mixed",
    allow_pathfind = true,

    gib_below = -60, gib_head = "progs/h_shams.mdl", explosion_percent = 50,
    pain_damage = 400, pain_cooldown_ms = 2000, pain_chance = 100,
    sounds = {
        idle = "sound/shambler/sidle.opus", sight = "sound/shambler/ssight.opus",
        pain = "sound/shambler/shurt2.opus", death = "sound/shambler/sdeath.opus",
        attack = { "sound/shambler/melee1.opus", "sound/shambler/melee2.opus" },
        impact = "sound/shambler/smack.opus", missile = "sound/shambler/sattck1.opus",
        thunder = "sound/shambler/sboom.opus",
    },
    attacks = {
        { kind = "pound", chain = "smash", damage = 40, rolls = 3, range = 100 },
        { kind = "claw_r", chain = "swingr", damage = 20, rolls = 3, range = 100, forward = 10 },
        { kind = "claw_l", chain = "swingl", damage = 20, rolls = 3, range = 100, forward = 10 },
        { kind = "lightning", chain = "magic", projectile = "progs/s_light.mdl", damage = 10, range = 600, up = 40, side = 16,
          cooldown_ms = 2000, jitter_ms = 2000, pause_ms = 200 },
    },
    chains = {
        stand = { first = 0, count = 17, ai = "stand", next = "stand" },
        walk = { first = 17, count = 12, ai = "walk", next = "walk",
            distances = { 10, 9, 9, 5, 6, 12, 8, 3, 13, 9, 7, 7 }, events = { [12] = "idle_chance" } },
        run = { first = 29, count = 6, ai = "run", next = "run",
            distances = { 20, 24, 20, 20, 24, 20 }, events = { [6] = "idle_chance" } },
        smash = { first = 35, count = 12, ai = "charge", next = "run",
            distances = { 2, 6, 6, 5, 4, 1, 0, 0, 0, 0, 5, 4 }, events = { "swing", [10] = "strike" } },
        swingr = { first = 47, count = 9, ai = "charge", next = "run",
            distances = { 1, 8, 14, 7, 3, 6, 6, 3, 11 }, events = { "swing", [7] = "strike" } },
        swingl = { first = 56, count = 9, ai = "charge", next = "run",
            distances = { 5, 3, 7, 3, 7, 9, 5, 4, 8 }, events = { "swing", [7] = "strike" } },
        -- magic3 holds for two extra ticks. magic6 jumps directly to magic9.
        magic = { first = 65, count = 12, ai = "face", next = "run",
            events = { "windup", [3] = "charge", [4] = "glow", [5] = "glow",
                       [6] = "discharge", [9] = "bolt", [10] = "bolt" } },
        pain = { first = 77, count = 6, ai = "none", next = "run" },
        death = { first = 83, count = 11, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "smash", iqm = "smash", fallback = "attack", marker = "strike", pose = 10 },
        { action = "attack", chain = "swingr", iqm = "swingr", fallback = "attack", marker = "strike", pose = 7 },
        { action = "attack", chain = "swingl", iqm = "swingl", fallback = "attack", marker = "strike", pose = 7 },
        { action = "attack", chain = "magic", iqm = "magic", fallback = "attack", marker = "discharge", pose = 6 },
    },
    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- Q1 shambler collision hull (setsize -32 -32 -24 / 32 32 64).
        bbox  = {
            mins = { -32, -32, -24 },
            maxs = {  32,  32,  64 },
        },
    },
}
