-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/dog.qc.
return {
    archetype    = "mechanized_male",
    name         = "dog",
    display_name = "Dog",
    nicknames    = { "dog", "rottweiler" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 55, aggression = 80, discipline = 30,
        loyalty = 85, curiosity = 80, stability = 30, variation = 20,
    },
    stats = { health = 25 },
    combat_style = "melee",
    allow_pathfind = true,
    sounds = {
        sight = "sound/dog/dsight.opus", idle = "sound/dog/idle.opus",
        pain = "sound/dog/dpain1.opus", death = "sound/dog/ddeath.opus",
        attack = "sound/dog/dattack1.opus",
    },
    attacks = {
        { kind = "bite", chain = "bite", range = 100, damage = 8, rolls = 3 },
        { kind = "leap", chain = "leap", forward = 300, up = 200,
          min_range = 80, range = 150, damage = 10, bonus = 10, impact_speed = 300 },
    },
    chains = {
        bite = { first = 0, count = 8, ai = "charge", next = "run",
            distances = { 10, 10, 10, 10, 10, 10, 10, 10 }, events = { [4] = "bite" } },
        death = { first = 8, count = 9, ai = "none", next = "hold", events = { "nonsolid" } },
        deathb = { first = 17, count = 9, ai = "none", next = "hold", events = { "nonsolid" } },
        pain = { first = 26, count = 6, ai = "none", next = "run" },
        painb = { first = 32, count = 16, ai = "none", next = "run",
            overrides = { [3] = "pain", [4] = "pain", [5] = "pain", [6] = "pain",
                [8] = "pain", [10] = "pain" },
            distances = { 0, 0, 4, 12, 12, 2, 0, 4, 0, 10 } },
        run = { first = 48, count = 12, ai = "run", next = "run",
            distances = { 16, 32, 32, 20, 64, 32, 16, 32, 32, 20, 64, 32 },
            events = { "idle_chance" } },
        leap = { first = 60, count = 9, ai = "none", next = "hold",
            overrides = { "face", "face" }, events = { [2] = "launch" } },
        stand = { first = 69, count = 9, ai = "stand", next = "stand" },
        walk = { first = 78, count = 8, ai = "walk", next = "walk",
            distances = { 8, 8, 8, 8, 8, 8, 8, 8 }, events = { "idle_chance" } },
    },

    -- A dog cannot operate world activators (press buttons, etc.). Characters that
    -- omit this key default to being able to activate, so a plain player/bot can;
    -- an explicit false denies it. Read game-side via char:<name>:can_activate.
    can_activate = false,

    -- IQM poses are one-based. Markers align poses only, never dispatch gameplay.
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "bite", iqm = "bite", fallback = "attack", marker = "bite", pose = 4 },
        { action = "attack", chain = "leap", iqm = "leap", fallback = "attack", marker = "launch", pose = 2 },
        { action = "pain", chain = "pain", iqm = "pain", fallback = "idle" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },

    model = {
        extension = "mdl",
        parts = { "body" },
        skins = {},
        -- quakec_mg3 StartMonster applies MONSTER_SIZE_LARGE.
        bbox  = {
            mins = { -32, -32, -24 },
            maxs = {  32,  32,  64 },
        },
    },
}
