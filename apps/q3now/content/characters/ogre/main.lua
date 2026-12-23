-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Gameplay data from quake-rerelease-qc @634eefa, quakec_mg3/monsters/ogre.qc.
-- ogre — the Q1 chainsaw/grenade ogre, rendered as a character. A single-mesh `body`
-- part points at the Q1 ogre .mdl (re-homed to characters/ogre/models/body.mdl by the
-- import pipeline), registered MD3-shaped — no mesh conversion. Its animation comes from
-- the .mdl's own derived frame ranges: stand/walk/run/swing+smash+shoot+pull(attacks)/
-- pain*/death+bdeath, all mapped by the monster alias table (swing wins as the rendered
-- melee; the other attack beats collapse to the one attack code for now). Skins are empty:
-- the .mdl carries its embedded skin. The bbox is the ogre's own large hull.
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
