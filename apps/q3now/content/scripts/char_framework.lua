-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- scripts/char_framework.lua
-- Character manifest framework.
-- Loaded by sv_lua.c at init; installs wired.load_character and wired.load_bot.
--
-- wired.load_character(name, skill_norm) returns the merged profile and its public fields.
--   three-layer merge: _archetypes/_base/main.lua → _archetypes/{archetype}/main.lua
--   → characters/{name}/main.lua.  Top-level containers (model, sounds, stats, bot)
--   merge field-by-field; within bot, traits/aim/chats also merge field-by-field;
--   everything else (scalars, lists) replaces wholesale.
--
-- wired.load_bot(name):
--   three-layer merge: _archetypes/_base/bot/main.lua → _archetypes/{archetype}/bot/main.lua
--   → characters/{name}/bot/main.lua.  traits/aim/chats are sub-containers.

local M = {}

-- ── Utilities ─────────────────────────────────────────────────────────────────

local function log(msg)
    if wired and type(wired.print) == "function" then
        wired.print(msg)
    else
        print(msg)
    end
end

local schema = wired.load("characters/_archetypes/_base/schema")

-- ── wired.load_character(name, skill_norm) ────────────────────────────────────

function wired.load_character(name, _skill_norm)
    local base = wired.load("characters/_archetypes/_base/main")
    if type(base) ~= "table" then
        error("characters/_archetypes/_base/main.lua must return a table", 0)
    end

    local char = wired.load("characters/" .. name .. "/main")
    if type(char) ~= "table" then
        error(string.format(
            "characters/%s/main.lua must return a table, got %s",
            name, type(char)), 0)
    end

    -- Determine archetype; default to "humanoid_male".
    local archetype_name = (type(char.archetype) == "string" and char.archetype ~= "")
        and char.archetype or "humanoid_male"

    -- Load archetype manifest and merge over _base (optional — missing archetype file is ok).
    local arch_path = "characters/_archetypes/" .. archetype_name .. "/main"
    local ok_arch, arch = pcall(function() return wired.load(arch_path) end)
    if not (ok_arch and type(arch) == "table") then arch = {} end

    return schema.resolve(base, arch, char, name, log)
end

-- ── wired.load_bot(name) ──────────────────────────────────────────────────────

function wired.load_bot(name)
    local base = wired.load("characters/_archetypes/_base/bot/main")
    if type(base) ~= "table" then
        error("characters/_archetypes/_base/bot/main.lua must return a table", 0)
    end

    -- Determine archetype from character manifest (best-effort; default to "humanoid_male").
    local archetype_name = "humanoid_male"
    local ok_char, main_char = pcall(function()
        return wired.load("characters/" .. name .. "/main")
    end)
    if ok_char and type(main_char) == "table" then
        if type(main_char.archetype) == "string" and main_char.archetype ~= "" then
            archetype_name = main_char.archetype
        end
    end

    -- Load archetype bot/main (optional).
    local ok_arch, arch_bot = pcall(function()
        return wired.load("characters/_archetypes/" .. archetype_name .. "/bot/main")
    end)
    if not (ok_arch and type(arch_bot) == "table") then arch_bot = {} end

    -- Load character bot/main (optional).
    local charPath = "characters/" .. name .. "/bot/main"
    local ok_c, charBot = pcall(function() return wired.load(charPath) end)
    if not (ok_c and type(charBot) == "table") then charBot = {} end

    local result = schema.merge_bot(base, arch_bot, charBot)

    -- Load chats module (per-character if present, else _base).
    local chats_mod
    do
        local ok, loaded = pcall(wired.load, "characters/" .. name .. "/bot/chats")
        if ok and type(loaded) == "table" then
            chats_mod = loaded
        else
            local ok2, base_chats = pcall(wired.load, "characters/_archetypes/_base/bot/chats")
            if ok2 and type(base_chats) == "table" then chats_mod = base_chats end
        end
    end

    -- Map WiredBots event names to the chats{} rate keys in bot/main.lua.
    -- Keys not in this table fall through and use the event name directly
    -- (so new events like ctf_got_flag just need a matching key in chats{}).
    local EVENT_RATE_KEY = {
        game_enter    = "enterexitgame",
        game_exit     = "enterexitgame",
        level_start   = "startendlevel",
        level_end     = "startendlevel",
        kill          = "kill",
        death         = "death",
        enemy_suicide = "enemysuicide",
        hit_talking   = "hittalking",
        hit_nodeath   = "hitnodeath",
        hit_nokill    = "hitnokill",
        random        = "random",
        message       = "reply",
    }

    if chats_mod then
        result.on_chat = function(self, eventName, ctx)
            local rateKey = EVENT_RATE_KEY[eventName] or eventName
            local rateVal = self.chats and self.chats[rateKey]
            local rate
            if type(rateVal) == "number" then
                rate = rateVal
            elseif type(rateVal) == "table" then
                rate = type(rateVal[1]) == "number" and rateVal[1] or 0
            else
                rate = 0
            end
            if math.random() > rate then return nil end
            local fn = chats_mod[eventName]
            if type(fn) ~= "function" then return nil end
            return fn(ctx)
        end
    end

    return result
end

return M
