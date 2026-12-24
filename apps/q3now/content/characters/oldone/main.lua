-- SPDX-License-Identifier: GPL-2.0-or-later
-- SPDX-FileCopyrightText: 1996-2022 id Software LLC
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Base quakec/monsters/shub.qc. Replay shake1..15 three times, then
-- shake16..20. The MDL also contains a shake21 that QuakeC never uses.
local shake = { first = 46, ai = "none", next = "hold", poses = {}, events = {} }
local lights = ("mkkigecacegikmm"):rep(3) .. "gcba"
for i = 1, #lights do
    shake.poses[i] = i <= 45 and (i - 1) % 15 + 1 or i - 30
    shake.events[i] = lights:sub(i, i)
end
shake.count = #lights + 1
shake.poses[shake.count] = 20
shake.events[shake.count] = "burst"

return {
    archetype = "mechanized_male",
    name = "oldone", display_name = "Shub-Niggurath",
    role = "boss", selectable = false, allow_pathfind = false,
    stats = { health = 40000, speed = 0 },
    sounds = {
        idle = "sound/boss2/idle.opus", sight = "sound/boss2/sight.opus",
        death = "sound/boss2/death.opus", gib = "sound/boss2/pop2.opus",
        impact = "sound/misc/r_tele1.opus",
    },
    chains = {
        idle = { first = 0, count = 46, ai = "none", next = "idle" },
        shake = shake,
    },
    clips = {
        { action = "stand", chain = "idle", iqm = "old", fallback = "idle" },
        { action = "death", chain = "shake", iqm = "shake", fallback = "death" },
    },
    model = {
        parts = { "body" }, extension = "mdl", skins = {},
        bbox = { mins = { -160, -128, -24 }, maxs = { 160, 128, 256 } },
    },
}
