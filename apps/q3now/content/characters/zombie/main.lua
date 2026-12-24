-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec/monsters/zombie.qc.
return {
    archetype    = "mechanized_male",
    name         = "zombie",
    display_name = "Zombie",
    nicknames    = { "zombie" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 80, aggression = 55, discipline = 20,
        loyalty = 30, curiosity = 20, stability = 85, variation = 10,
    },
    stats = { health = 60 },
    combat_style = "ranged", attack = "ranged",
    allow_pathfind = true,

    -- Surviving hits reset health. Only a lethal blow ends the actor.
    stagger_damage = 9, knockdown_damage = 25, pain_reset_ms = 3000, prone_ms = 5000,
    gib_head = "progs/h_zombie.mdl",
    sounds = {
        idle = "sound/zombie/z_idle.opus", sight = "sound/zombie/z_idle.opus",
        run = "sound/zombie/z_idle1.opus", fixed = "sound/zombie/idle_w2.opus",
        pain = { "sound/zombie/z_pain.opus", "sound/zombie/z_pain1.opus" },
        death = "sound/zombie/z_gib.opus", fall = "sound/zombie/z_fall.opus",
        missile = "sound/zombie/z_shot1.opus", impact = "sound/zombie/z_hit.opus",
        miss = "sound/zombie/z_miss.opus",
    },
    attacks = {
        { kind = "flesh_a", chain = "atta", damage = 10, forward = 600, up = 200,
          projectile = "progs/zom_gib.mdl", fuse_ms = 2500, back = 10, left = 22, height = 6 },
        { kind = "flesh_b", chain = "attb", damage = 10, forward = 600, up = 200,
          projectile = "progs/zom_gib.mdl", fuse_ms = 2500, back = 10, left = 24, height = 5 },
        { kind = "flesh_c", chain = "attc", damage = 10, forward = 600, up = 200,
          projectile = "progs/zom_gib.mdl", fuse_ms = 2500, back = 12, left = 19, height = 5 },
    },
    chains = {
        stand = { first = 0, count = 15, ai = "stand", next = "stand" },
        walk = { first = 15, count = 19, ai = "walk", next = "walk",
            distances = { 0, 2, 3, 2, 1, 0, 0, 0, 0, 0, 2, 2, 1 }, events = { [19] = "idle_chance" } },
        run = { first = 34, count = 18, ai = "run", next = "run",
            distances = { 1, 1, 0, 1, 2, 3, 4, 4, 2, 0, 0, 0, 2, 4, 6, 7, 3, 8 },
            events = { [18] = "idle_run_chance" } },
        atta = { first = 52, count = 13, ai = "face", next = "run", events = { [13] = "flesh" } },
        -- attb14 repeats the thirteenth pose before releasing the projectile.
        attb = { first = 65, count = 14, ai = "face", next = "run", events = { [14] = "flesh_repeat" } },
        attc = { first = 79, count = 12, ai = "face", next = "run", events = { [12] = "flesh" } },
        pain = { first = 91, count = 12, ai = "pain", next = "run",
            distances = { 0, 3, 1, 1, 3, 1 }, overrides = { [2] = "painforward", [3] = "painforward" } },
        painb = { first = 103, count = 28, ai = "pain", next = "run",
            distances = { 0, 2, 8, 6, 2, [25] = 1 }, overrides = { [25] = "painforward" },
            events = { [9] = "fall" } },
        painc = { first = 131, count = 18, ai = "pain", next = "run",
            distances = { [3] = 3, [4] = 1, [11] = 1, [12] = 1 },
            overrides = { [11] = "painforward", [12] = "painforward" } },
        paind = { first = 149, count = 13, ai = "pain", next = "run", distances = { [9] = 1 } },
        paine = { first = 162, count = 30, ai = "pain", next = "run",
            distances = { 0, 8, 5, 3, 1, 2, 1, 1, 2, [25] = 5, [26] = 3, [27] = 1, [28] = 1 },
            overrides = { [25] = "painforward", [26] = "painforward", [27] = "painforward" },
            events = { [10] = "down", [11] = "prone", [12] = "rise" } },
        cruc = { first = 192, count = 6, ai = "none", next = "cruc" },
    },
    clips = {
        { action = "stand", chain = "stand", iqm = "idle", fallback = "stand" },
        { action = "stand", chain = "cruc", iqm = "cruc", fallback = "stand" },
        { action = "walk", chain = "walk", iqm = "walk", fallback = "run" },
        { action = "run", chain = "run", iqm = "run", fallback = "walk" },
        { action = "attack", chain = "atta", iqm = "atta", fallback = "attack" },
        { action = "attack", chain = "attb", iqm = "attb", fallback = "attack" },
        { action = "attack", chain = "attc", iqm = "attc", fallback = "attack" },
    },
    model = {
        parts = { "body" },
        extension = "mdl",
        skins = {},
        -- Q1 zombie collision hull (setsize -16 -16 -24 / 16 16 40) — human-ish.
        bbox  = {
            mins = { -16, -16, -24 },
            maxs = {  16,  16,  40 },
        },
    },
}
