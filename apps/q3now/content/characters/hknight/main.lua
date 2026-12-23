-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/hknight.qc.
return {
    archetype    = "mechanized_male",
    name         = "hknight",
    display_name = "Hell Knight",
    nicknames    = { "hknight", "hell_knight" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 75, aggression = 65, discipline = 75,
        loyalty = 80, curiosity = 35, stability = 70, variation = 15,
    },
    stats = { health = 250 },
    combat_style = "mixed",
    allow_pathfind = true,
    gib_below = -40, gib_head = "progs/h_hellkn.mdl",
    pain_chance = 100, pain_cooldown_ms = 1000, pain_damage = 30, pain_reset_ms = 5000,
    sounds = {
        sight = "sound/hknight/sight1.opus", idle = "sound/hknight/idle.opus",
        pain = "sound/hknight/pain1.opus", death = "sound/hknight/death1.opus",
        attack = "sound/hknight/slash1.opus", missile = "sound/hknight/attack1.opus",
        impact = "sound/hknight/hit.opus",
    },
    attacks = {
        { kind = "slice", chain = "slice", range = 60, damage = 3, rolls = 3 },
        { kind = "smash", chain = "smash", range = 60, damage = 3, rolls = 3 },
        { kind = "combo", chain = "combo", range = 60, damage = 3, rolls = 3 },
        { kind = "rush", chain = "rush", range = 60, min_range = 80, height = 20,
          cooldown_ms = 2000, damage = 3, rolls = 3 },
        { kind = "volley", chain = "magic", damage = 9, forward = 300, spread = 0.1,
          yaw_step = 6, min_offset = -2, projectile = "progs/k_spike.mdl",
          near_chance = 20, mid_chance = 5, cooldown_ms = 2000 },
    },
    chains = {
        stand = { first = 0, count = 9, ai = "stand", next = "stand" },
        walk = { first = 9, count = 20, ai = "walk", next = "walk", events = { "idle_chance" },
            distances = { 2, 5, 5, 4, 4, 2, 2, 3, 3, 4, 3, 4, 6, 2, 2, 4, 3, 3, 3, 2 } },
        run = { first = 29, count = 8, ai = "run", next = "run", events = { "idle_chance" },
            distances = { 20, 25, 18, 16, 14, 25, 21, 13 } },
        pain = { first = 37, count = 5, ai = "none", next = "run" },
        death = { first = 42, count = 12, ai = "forward", next = "hold",
            distances = { 10, 8, 7, 0, 0, 0, 0, 10, 11 }, events = { [3] = "nonsolid" } },
        deathb = { first = 54, count = 9, ai = "none", next = "hold", events = { [3] = "nonsolid" } },
        rush = { first = 63, count = 16, ai = "charge", next = "run",
            distances = { 20, 25, 18, 16, 14, 20, 21, 13, 20, 20, 18, 16, 14, 25, 21, 13 },
            events = { [6] = "strike", [7] = "strike", [8] = "strike", [9] = "strike", [10] = "strike", [11] = "strike" } },
        slice = { first = 112, count = 10, ai = "charge", next = "run", overrides = { [9] = "none" },
            distances = { 9, 6, 13, 4, 7, 15, 8, 2, 0, 3 },
            events = { "swing", [5] = "strike", [6] = "strike", [7] = "strike", [8] = "strike", [9] = "strike" } },
        smash = { first = 122, count = 11, ai = "charge", next = "run",
            distances = { 1, 13, 9, 11, 10, 7, 12, 2, 3, 0, 0 },
            events = { "swing", [5] = "strike", [6] = "strike", [7] = "strike", [8] = "strike", [9] = "strike" } },
        combo = { first = 133, count = 22, ai = "charge", next = "run",
            overrides = { [4] = "none", [5] = "none", [6] = "none" },
            distances = { 2, 0, 0, 0, 0, 0, 1, 4, 5, 3, 2, 2, 0, 0, 0, 1, 1, 3, 4, 6, 7, 3 },
            events = { "swing", [4] = "strike", [5] = "strike", [6] = "strike",
                [10] = "strike", [11] = "strike", [12] = "strike",
                [17] = "strike", [18] = "strike", [19] = "strike" } },
        magic = { first = 155, count = 11, ai = "none", next = "run",
            overrides = { "face", "face", "face", "face", "face" },
            events = { [6] = "spike", [7] = "spike", [8] = "spike", [9] = "spike",
                [10] = "spike", [11] = "spike" } },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "slice", iqm = "slice", fallback = "attack" },
        { action = "attack", chain = "smash", iqm = "smash", fallback = "attack" },
        { action = "attack", chain = "combo", iqm = "combo", fallback = "attack" },
        { action = "attack", chain = "rush", iqm = "rush", fallback = "attack" },
        { action = "attack", chain = "magic", iqm = "magic", fallback = "attack" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -16, -16, -24 }, maxs = { 16, 16, 32 } },
    },
}
