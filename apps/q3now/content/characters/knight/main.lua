-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/knight.qc.
return {
    archetype    = "mechanized_male",
    name         = "knight",
    display_name = "Knight",
    nicknames    = { "knight", "swordknight" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 75, aggression = 65, discipline = 75,
        loyalty = 80, curiosity = 35, stability = 70, variation = 15,
    },
    stats = { health = 75 },
    combat_style = "melee",
    allow_pathfind = true,

    gib_below = -40,
    pain_chance = 85,
    pain_cooldown_ms = 1000,
    sounds = {
        sight = "sound/knight/ksight.opus", idle = "sound/knight/idle.opus",
        pain = "sound/knight/khurt.opus", death = "sound/knight/kdeath.opus",
        attack = { "sound/knight/sword1.opus", "sound/knight/sword2.opus" },
    },
    attacks = {
        { kind = "swing", chain = "swing", range = 60, damage = 3, rolls = 3 },
        { kind = "flyby", chain = "flyby", range = 60, min_range = 80, side = 30, damage = 3, rolls = 3 },
    },
    chains = {
        stand = { first = 0, count = 9, ai = "stand", next = "stand" },
        run = { first = 9, count = 8, ai = "run", next = "run",
            distances = { 16, 20, 13, 7, 16, 20, 14, 6 }, events = { "idle_chance" } },
        flyby = { first = 17, count = 11, ai = "charge_side", next = "run",
            overrides = { [1] = "charge", [11] = "charge" },
            distances = { 20, 20, 20, 20, 20, 20, 20, 20, 20, 20, 10 },
            events = { "swing_random", [5] = "strike", [6] = "strike", [7] = "strike",
                [8] = "strike", [9] = "strike" } },
        pain = { first = 28, count = 3, ai = "none", next = "run" },
        painb = { first = 31, count = 11, ai = "painforward", next = "run",
            distances = { 0, 3, 0, 0, 2, 4, 2, 5, 5, 0, 0 } },
        -- knight_atk10 returns to run without playing attackb11.
        swing = { first = 42, count = 10, ai = "charge", next = "run",
            distances = { 0, 7, 4, 0, 3, 4, 1, 3, 1, 5 },
            events = { "swing", [6] = "strike", [7] = "strike", [8] = "strike" } },
        walk = { first = 53, count = 14, ai = "walk", next = "walk",
            distances = { 3, 2, 3, 4, 3, 3, 3, 4, 3, 3, 2, 3, 4, 3 }, events = { "idle_chance" } },
        death = { first = 76, count = 10, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
        deathb = { first = 86, count = 11, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "swing", iqm = "swing", fallback = "attack", marker = "swing", pose = 1 },
        { action = "attack", chain = "flyby", iqm = "flyby", fallback = "attack", marker = "swing_random", pose = 1 },
        { action = "pain", chain = "pain", iqm = "pain", fallback = "idle" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },

    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- quakec_mg3 StartMonster applies MONSTER_SIZE_SMALL.
        bbox  = {
            mins = { -16, -16, -24 },
            maxs = {  16,  16,  32 },
        },
    },
}
