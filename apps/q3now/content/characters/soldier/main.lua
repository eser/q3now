-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/soldier.qc.
-- soldier — the Q1 grunt, rendered as a character. This is the first creature that
-- renders through the character path (CG_Creature → CG_CharacterMesh) instead of the
-- raw-model path: a single-mesh `body` part points at the Q1 soldier .mdl (re-homed to
-- characters/soldier/models/body.mdl by the import pipeline), which the character loader
-- registers MD3-shaped — no mesh conversion. Its animation comes from the .mdl's own
-- derived frame ranges (driven server-side by the behavior FSM's MANIM code), NOT from a
-- character animation table, so the `animations` inherited from the archetype is inert
-- here. Skins are empty on purpose: the .mdl carries its own embedded skin, so the render
-- leaves customShader/customSkin unset and the model's own texture shows.
return {
    archetype    = "mechanized_male",
    name         = "soldier",
    display_name = "Soldier",
    nicknames    = { "soldier", "grunt_q1" },
    role         = "rusher",

    -- Creature-only: spawnable as a monster (loaded by name), hidden from the
    -- player character-select screen. Player characters omit this key and default
    -- to selectable = true.
    selectable   = false,

    personality = {
        courage = 50, aggression = 50, discipline = 75,
        loyalty = 70, curiosity = 45, stability = 55, variation = 25,
    },
    stats = { health = 30 },
    combat_style = "ranged",
    allow_pathfind = true,
    sounds = {
        sight = "sound/soldier/sight1.opus", idle = "sound/soldier/idle.opus",
        pain = { "sound/soldier/pain1.opus", "sound/soldier/pain2.opus" },
        death = "sound/soldier/death1.opus", attack = "sound/soldier/sattck1.opus",
    },
    attacks = {
        { kind = "shotgun", chain = "shoot", pellets = 4, damage = 4, spread = 0.1 },
    },
    chains = {
        stand = { first = 0, count = 8, ai = "stand", next = "stand" },
        death = { first = 8, count = 10, ai = "none", next = "hold",
            events = { [3] = "nonsolid" } },
        deathc = { first = 18, count = 11, ai = "none", next = "hold",
            overrides = { [2] = "back", [4] = "back", [5] = "back", [6] = "back" },
            distances = { 0, 5, 0, 13, 3, 4 }, events = { [3] = "nonsolid" } },
        pain = { first = 40, count = 6, ai = "none", next = "run",
            overrides = { [6] = "pain" }, distances = { [6] = 1 } },
        painb = { first = 46, count = 14, ai = "none", next = "run",
            overrides = { [2] = "painforward", [3] = "painforward", [12] = "pain" },
            distances = { [2] = 13, [3] = 9, [12] = 2 } },
        painc = { first = 60, count = 13, ai = "none", next = "run",
            overrides = { [2] = "pain", [5] = "painforward", [6] = "painforward",
                [8] = "pain", [9] = "painforward", [10] = "painforward",
                [11] = "painforward", [12] = "painforward" },
            distances = { 0, 1, 0, 0, 1, 1, 0, 1, 4, 3, 6, 8 } },
        run = { first = 73, count = 8, ai = "run", next = "run",
            distances = { 11, 15, 10, 10, 8, 15, 10, 8 }, events = { "idle_chance" } },
        shoot = { first = 81, count = 9, ai = "face", next = "run",
            events = { [5] = "fire", [7] = "check_refire" } },
        walk = { first = 90, count = 24, ai = "walk", next = "walk",
            distances = { 1, 1, 1, 1, 2, 3, 4, 4, 2, 2, 2, 1, 0, 1, 1, 1, 3, 3, 3, 3, 2, 1, 1, 1 },
            events = { "idle_chance" } },
    },

    model = {
        -- Single-mesh body: overrides the archetype's 3-part head/upper/lower default.
        -- Resolves to characters/soldier/models/body.mdl (the re-homed Q1 soldier.mdl).
        parts = { "body" },
        -- Empty: the .mdl's embedded skin renders; no manifest skin is applied.
        skins = {},
        -- quakec_mg3 StartMonster applies MONSTER_SIZE_SMALL.
        bbox  = {
            mins = { -16, -16, -24 },
            maxs = {  16,  16,  32 },
        },
    },
}
