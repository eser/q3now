-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
-- Small deterministic canvas for focus, timing and console integration tests.
local mode, palette, elapsed, hits = "home", "sunset", 0, 0
local transitions = {
    home = {play="boost"}, boost = {sail="play", back="home"},
    play = {pause="pause"}, pause = {back="play"}
}

function commands.load() end

function commands.navigate(action)
    mode = transitions[mode][action] or mode
    return mode
end

function commands.ui()
    local modal = mode == "pause" and "pause" or "none"
    local hud = (mode == "pause" or mode == "play") and "1" or "0"
    return "theme="..palette.." view="..mode.." modal="..modal.." hud="..hud
end

function commands.volley()
    return "fired="..hits.." damage="..hits
end

function commands.frame(args)
    local ms, key = args:match("^(%-?%d+) %d+ %d+ (%d+)")
    elapsed = elapsed + tonumber(ms)
    if key == "1" or key == "5" then
        if mode == "play" then hits = hits + 1
        else commands.navigate(mode == "home" and "play" or "sail") end
    elseif key == "2" then
        commands.navigate(mode == "play" and "pause" or "back")
    end
    draw(0, 0, 1280, 720, palette == "moon" and 0x182941 or 0xe78944)
    draw(0, 348, 1280, 24, 0x204c62)
    draw(20 + elapsed % 570, 335, 50, 50, 0xffedbc)
    draw(240, 400, 24, mode, 0xffffff)
end

local function action(name)
    return function(...)
        assert(select("#", ...) == 0)
        return commands.navigate(name)
    end
end

exports = {
    play=action("play"), sail=action("sail"), pause=action("pause"), back=action("back"),
    status=function(...) assert(select("#", ...) == 0) return mode end,
    theme=function(...)
        local name = ...
        assert(select("#", ...) == 0 or (select("#", ...) == 1 and
            (name == "moon" or name == "sunset")))
        palette = name or palette
        return palette
    end
}
