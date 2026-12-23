-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- game-v1 supplies a fresh connection snapshot for each console call.
exports = {}

function exports.status(...)
    assert(select("#", ...) == 0, "status() takes no arguments")
    if game.active then return "playing" end
    if game.connected then return "connected" end
    if game.connecting then return "connecting" end
    return "disconnected"
end

function exports.server(...)
    assert(select("#", ...) == 0, "server() takes no arguments")
    return game.server
end

-- The manager checks the instance again before connecting on the next frame.
function exports.connect(...)
    local host = ...
    assert(select("#", ...) == 1 and type(host) == "string"
        and host:match("^[%w%.%-%_:%[%]]+$"), "connect(host[:port])")
    return game.requestConnect(host)
end
