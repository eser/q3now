-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base game, quake-rerelease-qc @634eefa, quakec/monsters/fiend.qc.
return {
    archetype    = "mechanized_male",
    name         = "demon",
    display_name = "Fiend",
    nicknames    = { "demon", "fiend" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 90, aggression = 95, discipline = 20,
        loyalty = 30, curiosity = 50, stability = 35, variation = 10,
    },
    stats = { health = 300 },
    combat_style = "melee",
    allow_pathfind = true,

    gib_below = -80, gib_piece = 1, gib_head = "progs/h_demon.mdl",
    pain_chance = 100, pain_damage = 200, pain_cooldown_ms = 1000,
    pain_on_attempt = true,
    sounds = {
        sight = "sound/demon/sight2.opus", idle = "sound/demon/idle1.opus",
        attack = "sound/demon/djump.opus", impact = "sound/demon/dhit2.opus",
        pain = "sound/demon/dpain1.opus", death = "sound/demon/ddeath.opus",
        gib = "sound/player/udeath.opus",
    },
    attacks = {
        { kind = "swing", chain = "attacka", range = 100, forward = 12, damage = 10, bonus = 5,
          side = 200, projectile = "progs/zom_gib.mdl" },
        { kind = "leap", chain = "leap", forward = 600, up = 250,
          min_range = 100, range = 200, far_chance = 10, damage = 40, bonus = 10,
          impact_speed = 400, land_pose = 11, retry_ms = 3000 },
    },
    chains = {
        stand = { first = 0, count = 13, ai = "stand", next = "stand" },
        walk = { first = 13, count = 8, ai = "walk", next = "walk",
            distances = { 8, 6, 6, 7, 4, 6, 10, 10 }, events = { "idle_chance" } },
        run = { first = 21, count = 6, ai = "run", next = "run",
            distances = { 20, 15, 36, 20, 15, 36 }, events = { "idle_chance" } },
        leap = { first = 27, count = 12, ai = "none", next = "run",
            overrides = { "face", "face", "face", "face" }, events = { [4] = "launch" } },
        pain = { first = 39, count = 6, ai = "none", next = "run" },
        death = { first = 45, count = 9, ai = "none", next = "hold", events = { [6] = "nonsolid" } },
        attacka = { first = 54, count = 15, ai = "charge", next = "run",
            distances = { 4, 0, 0, 1, 2, 1, 6, 8, 4, 2, 0, 5, 8, 4, 4 },
            events = { [5] = "strike", [11] = "strike" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "stand", fallback = "idle" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "leap", iqm = "leap", fallback = "attack", marker = "launch", pose = 4 },
        { action = "attack", chain = "attacka", iqm = "attacka", fallback = "attack" },
        { action = "pain", chain = "pain", iqm = "pain", fallback = "idle" },
        { action = "death", chain = "death", iqm = "death", fallback = "dead" },
    },

    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- Q1 fiend collision hull (setsize -32 -32 -24 / 32 32 64).
        bbox  = {
            mins = { -32, -32, -24 },
            maxs = {  32,  32,  64 },
        },
    },
}
