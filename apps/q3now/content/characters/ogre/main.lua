-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/ogre.qc.
return {
    archetype    = "mechanized_male",
    name         = "ogre",
    display_name = "Ogre",
    nicknames    = { "ogre" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 60, aggression = 70, discipline = 35,
        loyalty = 40, curiosity = 55, stability = 45, variation = 20,
    },
    stats = { health = 200 },
    combat_style = "mixed",
    allow_pathfind = true,

    gib_below = -80, drop_rockets = 2,
    sounds = {
        idle = "sound/ogre/ogidle.opus", run = "sound/ogre/ogidle2.opus",
        drag = "sound/ogre/ogdrag.opus", sight = "sound/ogre/ogwake.opus",
        pain = "sound/ogre/ogpain1.opus", death = "sound/ogre/ogdth.opus",
        attack = "sound/ogre/ogsawatk.opus", missile = "sound/weapons/grenade.opus",
        impact = "sound/weapons/bounce.opus",
    },
    attacks = {
        { kind = "saw", chain = "swing", range = 100, damage = 4, rolls = 3, forward = 10, yaw_step = 25 },
        { kind = "chop", chain = "smash", range = 100, damage = 4, rolls = 3, forward = 10, pause_ms = 200 },
        { kind = "grenade", chain = "shoot", damage = 40, forward = 600, up = 200,
          fuse_ms = 2500, cooldown_ms = 1000, jitter_ms = 2000 },
    },
    chains = {
        stand = { first = 0, count = 9, ai = "stand", next = "stand", events = { [5] = "idle_chance" } },
        walk = { first = 9, count = 16, ai = "walk", next = "walk",
            distances = { 3, 2, 2, 2, 2, 5, 3, 2, 3, 1, 2, 3, 3, 3, 3, 4 },
            events = { [3] = "idle_chance", [6] = "drag_chance" } },
        run = { first = 25, count = 8, ai = "run", next = "run",
            distances = { 9, 12, 8, 22, 16, 4, 13, 24 }, events = { "run_chance" } },
        swing = { first = 33, count = 14, ai = "charge", next = "run",
            distances = { 11, 1, 4, 13, 9, 0, 0, 0, 0, 0, 0, 3, 8, 9 },
            events = { "swing", [5] = "saw", [6] = "saw", [7] = "saw", [8] = "saw",
                [9] = "saw", [10] = "saw", [11] = "saw" } },
        smash = { first = 47, count = 14, ai = "charge", next = "run",
            distances = { 6, 0, 0, 1, 4, 4, 4, 10, 13, 0, 2, 0, 4, 12 },
            events = { "swing", [6] = "saw", [7] = "saw", [8] = "saw", [9] = "saw",
                [10] = "saw", [11] = "saw_pause" } },
        -- nail2 and nail3 both use shoot2.
        shoot = { first = 61, count = 6, ai = "face", next = "run",
            events = { [2] = "hold", [3] = "grenade" } },
        pain = { first = 67, count = 5, ai = "none", next = "run", weight = 25, cooldown_ms = 1000 },
        painb = { first = 72, count = 3, ai = "none", next = "run", weight = 25, cooldown_ms = 1000 },
        painc = { first = 75, count = 6, ai = "none", next = "run", weight = 25, cooldown_ms = 1000 },
        paind = { first = 81, count = 16, ai = "pain", next = "run", weight = 13, cooldown_ms = 2000,
            distances = { 0, 10, 9, 4 } },
        paine = { first = 97, count = 15, ai = "pain", next = "run", weight = 12, cooldown_ms = 2000,
            distances = { 0, 10, 9, 4 } },
        death = { first = 112, count = 14, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
        deathb = { first = 126, count = 10, ai = "forward", next = "hold",
            distances = { 0, 5, 0, 1, 3, 7, 25 }, events = { [3] = "nonsolid" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "swing", iqm = "swing", fallback = "attack" },
        { action = "attack", chain = "smash", iqm = "smash", fallback = "attack" },
        { action = "attack", chain = "shoot", iqm = "shoot", fallback = "attack", marker = "grenade", pose = 3 },
    },
    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- Q1 ogre collision hull (setsize -32 -32 -24 / 32 32 64).
        bbox  = {
            mins = { -32, -32, -24 },
            maxs = {  32,  32,  64 },
        },
    },
}
