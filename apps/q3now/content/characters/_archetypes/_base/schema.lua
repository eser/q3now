-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Shared by the native client, character cook and server. Only explicitly
-- projected scalars cross the char:<name>:<field> boundary.
-- Levenshtein distance for "did you mean?" suggestions.
local function edit_dist(a, b)
    local la, lb = #a, #b
    if la == 0 then return lb end
    if lb == 0 then return la end
    local prev = {}
    for j = 0, lb do prev[j] = j end
    for i = 1, la do
        local curr = { [0] = i }
        local ai = a:sub(i, i)
        for j = 1, lb do
            if ai == b:sub(j, j) then
                curr[j] = prev[j - 1]
            else
                curr[j] = 1 + math.min(prev[j], curr[j - 1], prev[j - 1])
            end
        end
        prev = curr
    end
    return prev[lb]
end

local function suggest(key, valid_set)
    local best, best_d = nil, 3 -- accept edit distance ≤ 2
    for k in pairs(valid_set) do
        local d = edit_dist(key, k)
        if d < best_d then best, best_d = k, d end
    end
    return best
end

local function keys(names)
    local set = {}
    for name in names:gmatch("%S+") do set[name] = true end
    return set
end

local top = keys([[bot name display_name nicknames bio role archetype model sounds stats personality selectable
    bot_eligible movement attack can_activate combat_style allow_pathfind chains attacks clips drop_shells drop_rockets drop_cells
    death_damage gib_below gib_head gib_piece pain_on_attempt pain_chance pain_cooldown_ms pain_damage pain_reset_ms explosion_percent stagger_damage knockdown_damage prone_ms]])
local model = keys("root parts icon headoffset skins bbox extension")
local sounds = keys([[gender footsteps death1 death2 death3 jump1 pain25 pain50 pain75 pain100
    falling1 gasp1 drown1 fall1 taunt1 sight idle run drag pain death attack missile impact thunder miss fall fixed rise gib]])
local personality = keys("courage aggression discipline loyalty curiosity stability variation")
local stats = keys("health speed")
local chainKeys = keys("first count ai distances overrides events poses stride start_pose turn_frames next weight cooldown_ms")
local attackKeys = keys("kind chain pellets spread range min_range forward up damage rolls bonus impact_speed side height cooldown_ms yaw_step min_offset projectile near_chance mid_chance fuse_ms jitter_ms pause_ms back left reach left_ms right_ms melee_chance far_chance bounce up_jitter land_pose retry_ms homing_speed delay_per_unit min_delay_ms turn_ms spin zombie_damage splash")
local attackEvents = { shotgun = "fire", bite = "bite", leap = "launch", swing = "strike", flyby = "strike",
    slice = "strike", smash = "strike", combo = "strike", rush = "strike", volley = "spike", saw = "saw", chop = "saw", grenade = "grenade",
    pound = "strike", claw_r = "strike", claw_l = "strike", lightning = "discharge",
    flesh_a = "flesh", flesh_b = "flesh_repeat", flesh_c = "flesh", fast = "fast", laser = "laser", homing = "homing" }
local ai = keys("none stand walk run charge charge_side face pain painforward back forward")
local styles = keys("ranged melee mixed")

local function integer(n, lo, hi)
    return type(n) == "number" and n >= lo and n <= hi and n % 1 == 0
end

local function identifier(s)
    return type(s) == "string" and #s <= 32 and s:match("^[a-z][a-z0-9_]*$")
end

local function validate(spec, name, warn)
    local function check(ok, field)
        if not ok then error("characters/" .. name .. "/main.lua: invalid " .. field, 0) end
    end
    local function known(t, valid, path)
        check(type(t) == "table", path)
        for k in pairs(t) do
            check(type(k) == "string", path)
            if not valid[k] then
                local hint = suggest(k, valid)
                local msg = "characters/" .. name .. "/main.lua: unknown key " .. path .. k
                if hint then msg = msg .. " (did you mean '" .. hint .. "'?)" end
                if warn then warn(msg) end
            end
        end
    end
    local function array(t, limit, path)
        check(type(t) == "table" and #t > 0 and #t <= limit, path)
        local count = 0
        for i in pairs(t) do
            check(integer(i, 1, #t), path)
            count = count + 1
        end
        check(count == #t, path)
        return count
    end

    known(spec, top, "")
    known(spec.model, model, "model.")
    known(spec.sounds, sounds, "sounds.")
    known(spec.stats, stats, "stats.")
    check(type(spec.display_name) == "string" and spec.display_name ~= "", "display_name")
    check(spec.name == nil or (type(spec.name) == "string" and spec.name ~= ""), "name")

    local out = {}
    for key, bounds in pairs({death_damage = {1, 65535}, gib_below = {-65535, 0}, pain_chance = {0, 100}, pain_cooldown_ms = {0, 60000},
        stagger_damage = {1, 65535}, knockdown_damage = {1, 65535}, prone_ms = {1, 60000},
        explosion_percent = {1, 100}, pain_damage = {1, 65535}, pain_reset_ms = {0, 60000}}) do
        if spec[key] ~= nil then
            check(integer(spec[key], bounds[1], bounds[2]), key)
            out[key] = tostring(spec[key])
        end
    end
    if spec.gib_piece ~= nil then
        check(integer(spec.gib_piece, 1, 2) and spec.gib_head, "gib_piece")
        out.gib_piece = tostring(spec.gib_piece)
    end
    if spec.gib_head ~= nil then
        check(type(spec.gib_head) == "string" and #spec.gib_head < 64
            and spec.gib_head:match("^progs/h_[%w_]+%.mdl$"), "gib_head")
        out.gib_head = spec.gib_head
    end
    if spec.drop_cells ~= nil then
        check(integer(spec.drop_cells, 1, 255) and not spec.drop_shells and not spec.drop_rockets, "drop_cells")
        out.drop_cells = tostring(spec.drop_cells)
    end
    if spec.drop_rockets ~= nil then
        check(integer(spec.drop_rockets, 1, 255) and not spec.drop_shells, "drop_rockets")
        out.drop_rockets = tostring(spec.drop_rockets)
    end
    if spec.drop_shells ~= nil then
        check(integer(spec.drop_shells, 1, 255), "drop_shells")
        out.drop_shells = tostring(spec.drop_shells)
    end
    for _, k in ipairs({"selectable", "bot_eligible", "can_activate", "allow_pathfind"}) do
        if spec[k] ~= nil then
            check(type(spec[k]) == "boolean", k)
            out[k] = spec[k] and "1" or "0"
        end
    end
    if spec.movement ~= nil then
        check(spec.movement == "ground" or spec.movement == "fly" or spec.movement == "swim", "movement")
        out.movement = spec.movement
    end
    -- Legacy attack describes the generic FSM's projectile/swing implementation.
    -- A tactical ranged style alone must never give a soldier Chthon's lavaball.
    if spec.attack ~= nil then
        check(spec.attack == "melee" or spec.attack == "ranged", "attack")
        out.attack = spec.attack
    end
    if spec.combat_style ~= nil then
        check(styles[spec.combat_style], "combat_style")
        out.combat_style = spec.combat_style
    end
    known(spec.personality, personality, "personality.")
    for k in pairs(personality) do
        local v = spec.personality[k]
        check(integer(v, 0, 100), "personality." .. k)
        out["personality." .. k] = tostring(v)
    end
    for k in pairs(stats) do
        local v = spec.stats[k]
        check(integer(v, k == "health" and 1 or 0, 2147483647), "stats." .. k)
        out["stats." .. k] = tostring(v)
    end

    for _, slot in ipairs({"sight", "idle", "drag", "run", "pain", "death", "attack", "missile", "impact", "thunder", "miss", "fall", "fixed", "rise", "gib"}) do
        local paths = spec.sounds[slot]
        if paths ~= nil then
            local prefix = "sounds." .. slot
            if type(paths) == "string" then paths = {paths} end
            out[prefix .. ".count"] = tostring(array(paths, 32, prefix))
            for i, path in ipairs(paths) do
                check(type(path) == "string" and #path < 64 and path:match("^[%w_%-][%w_./%-]*$")
                    and not path:find("..", 1, true), prefix)
                out[prefix .. "." .. i] = path
            end
            out[prefix] = paths[1]
        end
    end

    local chains = spec.chains or {}
    check(spec.chains == nil or type(spec.chains) == "table", "chains")
    local painWeight = 0
    for id, chain in pairs(chains) do
        check(identifier(id), "chain name")
        local prefix = "chains." .. id .. "."
        known(chain, chainKeys, prefix)
        check(integer(chain.first, 0, 65535), prefix .. "first")
        check(integer(chain.count, 1, 512), prefix .. "count")
        if chain.turn_frames then
            check((id == "walk" or id == "run") and integer(chain.turn_frames, 1, chain.count - 1)
                and not chain.stride and not chain.start_pose, prefix .. "turn_frames")
            out[prefix .. "turn_frames"] = tostring(chain.turn_frames)
        end
        if chain.start_pose then
            check((id == "walk" or id == "run") and integer(chain.start_pose, 1, chain.count)
                and not chain.stride, prefix .. "start_pose")
            out[prefix .. "start_pose"] = tostring(chain.start_pose)
        end
        if chain.stride ~= nil then
            check((id == "walk" or id == "run") and integer(chain.stride, 1, chain.count)
                and chain.count % chain.stride == 0, prefix .. "stride")
            out[prefix .. "stride"] = tostring(chain.stride)
        end
        if chain.weight or chain.cooldown_ms then
            check(id:match("^pain[b-e]?$") and integer(chain.weight, 1, 100)
                and integer(chain.cooldown_ms, 1, 60000), prefix .. "pain weights")
            painWeight = painWeight + chain.weight
            out[prefix .. "weight"] = tostring(chain.weight)
            out[prefix .. "cooldown_ms"] = tostring(chain.cooldown_ms)
        end
        if chain.poses then
            check(array(chain.poses, 255, prefix .. "poses") == chain.count, prefix .. "poses")
        end
        check(ai[chain.ai], prefix .. "ai")
        check(chain.next == "hold" or chains[chain.next], prefix .. "next")
        out[prefix .. "first"] = tostring(chain.first)
        out[prefix .. "count"] = tostring(chain.count)
        out[prefix .. "next"] = chain.next
        for _, k in ipairs({"distances", "overrides", "events"}) do
            if chain[k] ~= nil then
                check(type(chain[k]) == "table", prefix .. k)
                for i in pairs(chain[k]) do check(integer(i, 1, chain.count), prefix .. k) end
            end
        end
        for i = 1, chain.count do
            local step = prefix .. i .. "."
            if chain.poses then
                check(integer(chain.poses[i], 1, math.min(chain.count, 255)), step .. "pose")
                out[step .. "pose"] = tostring(chain.poses[i])
            end
            local call = chain.overrides and chain.overrides[i]
            if call == nil then call = chain.ai end
            check(ai[call], step .. "ai")
            local distance = chain.distances and chain.distances[i]
            if distance == nil then distance = 0 end
            check(type(distance) == "number" and distance >= -4096 and distance <= 4096, step .. "distance")
            out[step .. "ai"] = call
            out[step .. "distance"] = tostring(distance)
            if chain.events and chain.events[i] ~= nil then
                check(identifier(chain.events[i]), step .. "event")
                out[step .. "event"] = chain.events[i]
            end
        end
    end

    if spec.knockdown_damage then
        check(spec.stagger_damage and spec.stagger_damage <= spec.knockdown_damage
            and spec.knockdown_damage < spec.stats.health and spec.prone_ms and spec.pain_reset_ms
            and chains.pain and chains.painb and chains.painc and chains.paind and chains.paine, "knockdown")
        local events = chains.paine.events or {}
        local down, prone, rise
        for i, event in pairs(events) do
            if event == "down" then down = i elseif event == "prone" then prone = i elseif event == "rise" then rise = i end
        end
        check(down and prone and rise and down < prone and rise == prone + 1, "rise sequence")
    end
    check(painWeight == 0 or (painWeight == 100 and chains.pain and chains.pain.weight), "pain weights")
    if spec.pain_on_attempt ~= nil then
        check(type(spec.pain_on_attempt) == "boolean" and spec.pain_cooldown_ms and spec.pain_damage, "pain_on_attempt")
        out.pain_on_attempt = spec.pain_on_attempt and "1" or "0"
    end
    if spec.death_damage then
        check(chains.death and chains.death.count == 1 and spec.sounds and spec.sounds.death, "death_damage")
    end
    if spec.attacks ~= nil then
        out["attacks.count"] = tostring(array(spec.attacks, 32, "attacks"))
        local used, frames = {}, 0
        for i, attack in ipairs(spec.attacks) do
            local prefix = "attacks." .. i .. "."
            known(attack, attackKeys, prefix)
            check(identifier(attack.kind), prefix .. "kind")
            check(chains[attack.chain], prefix .. "chain")
            local event = attackEvents[attack.kind]
            if attack.kind == "lava" then
                local events = chains[attack.chain].events or {}
                local hands = {}
                for _, hand in pairs(events) do
                    check((hand == "left" or hand == "right") and not hands[hand], prefix .. "hand")
                    hands[hand] = true
                end
                check(hands.left and hands.right and integer(attack.forward, 1, 65535)
                    and attack.reach and attack.side and attack.height and integer(attack.fuse_ms, 1, 60000)
                    and integer(attack.damage, 1, 65535) and attack.bonus and integer(attack.splash, 1, 65535)
                    and type(attack.projectile) == "string" and attack.projectile:match("^progs/[%w_]+%.mdl$"),
                    prefix .. "lava")
            end
            if event then
                check(not used[attack.kind], prefix .. "duplicate kind")
                used[attack.kind] = true
                local chain = chains[attack.chain]
                frames = frames + chain.count
                check(frames <= 3 * 512, "attack frame budget")
                local found = false
                for _, e in pairs(chain.events or {}) do
                    check(e == event or ((attack.kind == "shotgun" or event == "laser") and e == "check_refire")
                        or ((event == "strike" or event == "saw") and e == "swing")
                        or (event == "homing" and e == "windup")
                        or (event == "fast" and e == "recover")
                        or (attack.kind == "chop" and e == "saw_pause")
                        or (event == "discharge" and (e == "windup" or e == "charge" or e == "glow" or e == "bolt"))
                        or (event == "grenade" and e == "hold")
                        or (attack.kind == "flyby" and e == "swing_random"), prefix .. "event")
                    if e == event then found = true end
                end
                check(found, prefix .. "missing " .. event)
                check(integer(attack.damage, 1, 65535), prefix .. "damage")
                if attack.kind == "shotgun" then
                    check(integer(attack.pellets, 1, 64) and type(attack.spread) == "number", prefix .. "shotgun")
                elseif event == "saw" then
                    check(integer(attack.rolls, 1, 32) and attack.range and attack.forward, prefix .. "saw")
                    if attack.kind == "chop" then check(attack.pause_ms, prefix .. "pause_ms") end
                elseif event == "laser" or event == "homing" then
                    if event == "laser" then
                        check(chain.poses and chain.events[chain.count] == "check_refire"
                            and integer(attack.fuse_ms, 1, 60000) and attack.reach and attack.side, prefix .. event)
                    else
                        for _, key in ipairs({"homing_speed", "delay_per_unit", "min_delay_ms", "turn_ms", "spin", "zombie_damage"}) do
                            check(integer(attack[key], 1, 65535), prefix .. key)
                        end
                    end
                    check(integer(attack.forward, 1, 65535) and attack.height and attack.cooldown_ms
                        and integer(attack.melee_chance, 0, 100) and integer(attack.near_chance, 0, 100)
                        and integer(attack.mid_chance, 0, 100) and type(attack.projectile) == "string"
                        and #attack.projectile < 64 and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. event)
                elseif event == "fast" then
                    check(spec.movement == "fly" and chain.poses and chain.events[1] == "fast"
                        and chain.events[chain.count] == "recover" and attack.forward and attack.spread
                        and attack.reach and attack.side and attack.height and attack.cooldown_ms
                        and integer(attack.left_ms, 1, 60000) and integer(attack.right_ms, attack.left_ms + 1, chain.count * 100 - 1)
                        and integer(attack.melee_chance, 0, 100) and integer(attack.near_chance, 0, 100)
                        and integer(attack.mid_chance, 0, 100) and type(attack.projectile) == "string"
                        and #attack.projectile < 64 and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. "fast")
                elseif event == "flesh" or event == "flesh_repeat" then
                    check(attack.forward and attack.up and attack.back and attack.left and attack.height
                        and integer(attack.fuse_ms, 1, 60000) and type(attack.projectile) == "string"
                        and #attack.projectile < 64 and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. "flesh")
                elseif event == "discharge" then
                    check(attack.range and attack.up and attack.side and attack.cooldown_ms
                        and attack.jitter_ms and attack.pause_ms and type(attack.projectile) == "string"
                        and #attack.projectile < 64 and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. "lightning")
                elseif event == "grenade" then
                    check(integer(attack.fuse_ms, 1, 60000) and attack.forward and attack.up
                        and attack.cooldown_ms and attack.jitter_ms, prefix .. "grenade")
                elseif event == "spike" then
                    check(attack.forward and attack.spread and attack.yaw_step and attack.cooldown_ms
                        and integer(attack.near_chance, 0, 100) and integer(attack.mid_chance, 0, 100)
                        and integer(attack.min_offset, -180, 180) and type(attack.projectile) == "string"
                        and #attack.projectile < 64 and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. "volley")
                elseif event == "strike" then
                    if attack.kind == "rush" then
                        check(attack.min_range and attack.height and attack.cooldown_ms, prefix .. "rush")
                    end
                    if attack.kind == "swing" and attack.bonus then
                        check(attack.range and attack.forward and not attack.rolls and attack.side
                            and type(attack.projectile) == "string" and #attack.projectile < 64
                            and attack.projectile:match("^progs/[%w_]+%.mdl$"), prefix .. "swing")
                    else
                        check(integer(attack.rolls, 1, 32) and attack.range, prefix .. "strike")
                    end
                    if attack.kind == "flyby" then
                        check(attack.min_range and attack.side, prefix .. "flyby")
                    end
                elseif attack.kind == "leap" and attack.bounce then
                    check(type(attack.bounce) == "number" and attack.bounce > 0 and attack.bounce <= 1
                        and chain.poses and chain.count <= 255 and not attack.land_pose and not attack.retry_ms and not attack.far_chance
                        and attack.forward and attack.up and attack.up_jitter and attack.bonus and attack.impact_speed
                        and integer(attack.near_chance, 0, 100) and integer(attack.mid_chance, 0, 100)
                        and integer(attack.cooldown_ms, 1, 60000), prefix .. "bounce")
                elseif attack.kind == "bite" then
                    check(integer(attack.rolls, 1, 32) and attack.range, prefix .. "bite")
                else
                    check(attack.forward and attack.up and attack.bonus and attack.impact_speed and
                        attack.range and attack.min_range and attack.min_range <= attack.range, prefix .. "leap")
                    if attack.land_pose or attack.retry_ms or attack.far_chance then
                        check(integer(attack.land_pose, 3, chain.count) and integer(attack.retry_ms, 100, 60000)
                            and integer(attack.far_chance, 0, 100), prefix .. "landing")
                        for pose, name in pairs(chain.events) do
                            check(name ~= "launch" or pose < attack.land_pose - 1, prefix .. "launch")
                        end
                    end
                end
            end
            for k in pairs(attackKeys) do
                local v = attack[k]
                if v ~= nil then
                    if k ~= "kind" and k ~= "chain" and k ~= "projectile" and k ~= "min_offset" then
                        check(type(v) == "number" and v >= 0 and v <= 65535, prefix .. k)
                    end
                    out[prefix .. k] = tostring(v)
                end
            end
        end
        check(used.flesh_a == used.flesh_b and used.flesh_a == used.flesh_c, "incomplete throws")
        check(used.pound == used.claw_r and used.pound == used.claw_l, "incomplete claw set")
        check(used.saw == used.chop, "incomplete saw pair")
        if used.slice or used.smash or used.combo then
            check(used.slice and used.smash and used.combo, "incomplete melee rotation")
        end
    end
    if spec.model and spec.model.extension then
        check(keys("mdl md3 iqm")[spec.model.extension], "model.extension")
    end
    -- The simulation owns the source time line. Resolve each named marker
    -- from the chain once so the client never duplicates event timings.
    if spec.clips ~= nil then
        local actions = keys("stand walk run attack pain death")
        local bindings, used = {}, {}
        for i = 1, array(spec.clips, 8, "clips") do
            local clip = spec.clips[i]
            local path = "clips." .. i .. "."
            known(clip, keys("action chain iqm fallback marker pose"), path)
            check(actions[clip.action], path .. "action")
            local chain = chains[clip.chain]
            check(chain and not used[clip.chain], path .. "chain")
            used[clip.chain] = true
            check(identifier(clip.iqm) and identifier(clip.fallback), path .. "iqm/fallback")
            local source = 0
            if clip.marker ~= nil or clip.pose ~= nil then
                check(identifier(clip.marker) and integer(clip.pose, 1, 65536), path .. "marker/pose")
                for frame, event in pairs(chain.events or {}) do
                    if event == clip.marker then
                        check(source == 0, path .. "duplicate marker")
                        source = frame
                    end
                end
                check(source > 0, path .. "marker")
            end
            -- A timed chain can revisit poses without extending into the next MDL clip.
            local sourceCount = chain.count
            if chain.poses then
                sourceCount = 0
                for _, pose in ipairs(chain.poses) do sourceCount = math.max(sourceCount, pose) end
            end
            bindings[i] = { action = clip.action, first = chain.first, count = sourceCount,
                clip = clip.iqm, fallback = clip.fallback, marker = source, pose = clip.pose or 0 }
        end
        spec.clips = bindings
    end
    return out
end

-- Only named containers inherit members. A list or a complete chain set
-- replaces its predecessor, including when the new list is empty.
local bot = { traits = {}, aim = {}, chats = {} }
local containers = { model = {}, sounds = {}, stats = {}, personality = {}, bot = bot }
local function merge(fields, ...)
    local result = {}
    for _, layer in ipairs({...}) do
        for k, v in pairs(layer) do
            if fields[k] and type(v) == "table" then
                result[k] = merge(fields[k], type(result[k]) == "table" and result[k] or {}, v)
            else
                result[k] = v
            end
        end
    end
    return result
end

-- Strip Q3 color codes (^N sequences) from a string; ^^ collapses to ^.
local function strip_color(s)
    return (s:gsub("%^%^", "\0"):gsub("%^%d", ""):gsub("\0", "^"))
end

local function resolve(base, arch, char, name, warn)
    local merged = merge(containers, base, arch, char)
    local fields = validate(merged, name, warn)

    -- Derive name from display_name if not explicitly set.
    if merged.name == nil or merged.name == "" then
        merged.name = strip_color(merged.display_name)
    end

    -- Ensure name matches directory (case-insensitive: "Visor" is valid in characters/visor/).
    if merged.name:lower() ~= name:lower() then
        error(string.format(
            "characters/%s/main.lua: name field '%s' does not match directory",
            name, tostring(merged.name)), 0)
    end

    return merged, fields
end

return {
    resolve = resolve,
    merge_bot = function(base, arch, char) return merge(bot, base, arch, char) end,
}
