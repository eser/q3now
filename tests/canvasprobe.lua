-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors
commands = {}
function draw() end
dofile("apps/canvasprobe/content/main.lua")
commands.load("")
assert(exports.status() == "home")
assert(exports.play() == "boost" and exports.sail() == "play")
assert(exports.pause() == "pause" and exports.back() == "play")
