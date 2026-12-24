-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/chthon.qc.
return {
    archetype    = "mechanized_male",
    name         = "boss",
    display_name = "Chthon",
    nicknames    = { "boss", "chthon" },
    role         = "boss",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen.
    selectable   = false,

    personality = {
        courage = 100, aggression = 90, discipline = 80,
        loyalty = 20, curiosity = 40, stability = 100, variation = 0,
    },
    stats = { health = 3 },
    combat_style = "ranged",
    allow_pathfind = false,

    attack = "ranged",
    sounds = {
        rise = "sound/boss1/out1.opus", sight = "sound/boss1/sight1.opus",
        impact = "sound/weapons/r_exp3.opus",
        missile = "sound/boss1/throw.opus", pain = "sound/boss1/pain.opus",
        death = "sound/boss1/death.opus",
    },
    attacks = {
        { kind = "lava", chain = "attack", projectile = "progs/lavaball.mdl",
          forward = 300, reach = 100, side = 100, height = 200, fuse_ms = 6000,
          damage = 100, bonus = 20, splash = 120 },
    },
    chains = {
        rise = { first = 0, count = 17, ai = "none", next = "attack",
            events = { "rise", "sight" } },
        idle = { first = 17, count = 31, ai = "face", next = "idle" },
        death = { first = 48, count = 10, ai = "none", next = "hold",
            poses = { 1,2,3,4,5,6,7,8,9,9 }, events = { "death", [9] = "sink", [10] = "finish" } },
        attack = { first = 57, count = 23, ai = "face", next = "attack",
            overrides = { [9] = "none", [20] = "none" }, events = { [9] = "right", [20] = "left" } },
        shocka = { first = 80, count = 10, ai = "none", next = "attack" },
        shockb = { first = 90, count = 10, ai = "none", next = "attack",
            poses = { 1,2,3,4,5,6,1,2,3,4 } },
        shockc = { first = 96, count = 10, ai = "none", next = "death" },
    },
    clips = {
        { action = "stand", chain = "rise", iqm = "rise", fallback = "idle" },
        { action = "stand", chain = "idle", iqm = "idle", fallback = "walk" },
        { action = "attack", chain = "attack", iqm = "attack", fallback = "throw" },
        { action = "pain", chain = "shocka", iqm = "shocka", fallback = "pain" },
        { action = "pain", chain = "shockb", iqm = "shockb", fallback = "pain" },
        { action = "pain", chain = "shockc", iqm = "shockc", fallback = "pain" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },

    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- Q1 Chthon collision hull (setsize -128 -128 -24 / 128 128 256) — a large boss.
        bbox  = {
            mins = { -128, -128, -24 },
            maxs = {  128,  128, 256 },
        },
    },
}
