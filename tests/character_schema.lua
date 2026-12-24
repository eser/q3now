-- SPDX-License-Identifier: GPL-3.0-or-later
-- SPDX-FileCopyrightText: 2024-present Wired Engine contributors

-- Run the actual server loader with a filesystem stand-in for the VFS.
wired = {
    load = function(path) return dofile(path .. ".lua") end,
    print = function(message) error(message, 0) end,
}
wired.load("scripts/char_framework")
local fields = {}
for _, path in ipairs(arg) do
    local name = assert(path:match("^characters/([^/]+)/main.lua$"))
    local profile, snapshot = wired.load_character(name, 0.5)
    assert(profile.name:lower() == name)
    for key, value in pairs(snapshot) do
        assert(type(key) == "string" and type(value) == "string", key)
    end
    assert(snapshot["stats.health"] == tostring(profile.stats.health))
    assert(snapshot["stats.speed"] == tostring(profile.stats.speed))
    fields[name] = snapshot
end

assert(fields.visor.bot_eligible == "1" and fields.grunt.bot_eligible == "1")
assert(fields.dog.can_activate == "0" and fields.soldier.can_activate == nil)
assert(fields.wizard.movement == "fly" and fields.boss.attack == "ranged")
local soldier, dog = fields.soldier, fields.dog
assert(soldier["stats.health"] == "30" and soldier["stats.speed"] == "320")
assert(soldier.combat_style == "ranged" and soldier.allow_pathfind == "1")
assert(soldier["chains.shoot.5.event"] == "fire" and soldier["chains.shoot.7.event"] == "check_refire")
assert(soldier["chains.run.1.distance"] == "11" and soldier["chains.painb.2.ai"] == "painforward")
assert(soldier["attacks.1.kind"] == "shotgun" and soldier["attacks.1.pellets"] == "4")
assert(soldier["attacks.1.damage"] == "4" and dog["attacks.1.rolls"] == "3")
assert(dog["attacks.2.range"] == "150" and dog["attacks.2.impact_speed"] == "300")
assert(soldier.drop_shells == "5" and not dog.drop_shells)
assert(soldier["sounds.pain.2"] == "sound/soldier/pain2.opus")
assert(dog["stats.health"] == "25" and dog["attacks.count"] == "2")
assert(dog["chains.leap.2.event"] == "launch" and dog["chains.bite.4.event"] == "bite")
assert(dog["sounds.sight"] == "sound/dog/dsight.opus")
assert(fields.ogre.combat_style == "mixed" and fields.wizard.allow_pathfind == "0")

local zombie = fields.zombie
assert(zombie["stats.health"] == "60" and zombie.knockdown_damage == "25" and zombie.stagger_damage == "9")
assert(zombie["chains.attb.14.event"] == "flesh_repeat" and zombie["attacks.2.left"] == "24")
assert(zombie["chains.paine.10.event"] == "down" and zombie["chains.paine.12.event"] == "rise")
assert(zombie.prone_ms == "5000" and not zombie["chains.death.first"])
assert(zombie["sounds.pain.2"] == "sound/zombie/z_pain1.opus")
local sham = fields.shambler
assert(sham["stats.health"] == "600" and sham.gib_below == "-60" and sham.explosion_percent == "50")
assert(sham["chains.magic.6.event"] == "discharge" and sham["chains.magic.9.event"] == "bolt")
assert(sham["attacks.4.projectile"] == "progs/s_light.mdl" and sham["attacks.4.range"] == "600")
assert(sham["sounds.thunder"] == "sound/shambler/sboom.opus" and sham["sounds.attack.2"] == "sound/shambler/melee2.opus")
local ogre = fields.ogre
assert(ogre["stats.health"] == "200" and ogre.gib_below == "-80" and ogre.drop_rockets == "2")
assert(ogre["chains.shoot.2.event"] == "hold" and ogre["chains.shoot.3.event"] == "grenade")
assert(ogre["attacks.3.fuse_ms"] == "2500" and ogre["attacks.3.damage"] == "40")
assert(ogre["chains.smash.11.event"] == "saw_pause" and ogre["chains.paind.weight"] == "13")
assert(ogre["sounds.drag"] == "sound/ogre/ogdrag.opus" and ogre["sounds.run"] == "sound/ogre/ogidle2.opus")
local hell = fields.hknight
assert(hell["stats.health"] == "250" and hell.gib_below == "-40")
assert(hell["chains.magic.6.event"] == "spike" and hell["chains.magic.11.event"] == "spike")
assert(hell["attacks.5.projectile"] == "progs/k_spike.mdl" and hell["attacks.5.min_offset"] == "-2")
assert(hell["chains.combo.19.event"] == "strike" and hell["chains.rush.6.event"] == "strike")
local knight = fields.knight
assert(knight.gib_below == "-40" and knight.pain_chance == "85" and knight.pain_cooldown_ms == "1000")
assert(knight["chains.swing.6.event"] == "strike" and knight["chains.flyby.9.event"] == "strike")
assert(knight["chains.flyby.2.ai"] == "charge_side" and knight["attacks.2.side"] == "30")
assert(knight["sounds.attack.2"] == "sound/knight/sword2.opus")
local schema = wired.load("characters/_archetypes/_base/schema")
local base = wired.load("characters/_archetypes/_base/main")
local arch = {stats = {speed = 123}, model = {parts = {"head", "upper"}}}
local function resolve(spec)
    return schema.resolve(base, arch, spec, "dog", wired.print)
end
local function resolveOgre(spec)
    return schema.resolve(base, arch, spec, "ogre", wired.print)
end
assert(resolveOgre(wired.load("characters/ogre/main")))
for _, mutate in ipairs({
    function(t) table.remove(t.attacks, 2) end,
    function(t) t.chains.paine.weight = 13 end,
    function(t) t.chains.painb.cooldown_ms = nil end,
    function(t) t.attacks[3].fuse_ms = 0 end,
    function(t) t.drop_shells = 1 end,
    function(t) t.chains.shoot.events[3] = "hold" end,
}) do
    local bad = wired.load("characters/ogre/main")
    mutate(bad)
    assert(not pcall(resolveOgre, bad))
end
local shub = fields.oldone
assert(shub["stats.health"] == "40000" and shub["chains.idle.count"] == "46")
assert(shub["chains.shake.31.pose"] == "1" and shub["chains.shake.46.pose"] == "16")
assert(shub["chains.shake.49.event"] == "a" and shub["chains.shake.50.event"] == "burst")
local boss = fields.boss
assert(boss["chains.rise.count"] == "17" and boss["attacks.1.forward"] == "300")
assert(boss["chains.attack.9.event"] == "right" and boss["chains.attack.20.event"] == "left")
assert(boss["chains.shockb.7.pose"] == "1" and boss["chains.death.10.event"] == "finish")
for _, mutate in ipairs({
    function(spec) spec.attacks[1].forward = 0 end,
    function(spec) spec.chains.attack.events[20] = "right" end,
}) do
    local bad = wired.load("characters/boss/main")
    mutate(bad)
    assert(not pcall(schema.resolve, base, arch, bad, "boss", wired.print))
end
local blob = fields.tarbaby
assert(blob["stats.health"] == "80" and blob.death_damage == "120")
assert(blob["chains.jump.5.event"] == "launch" and blob["chains.jump.11.pose"] == "7")
assert(blob["chains.walk.10.distance"] == "0" and blob["chains.walk.11.distance"] == "2")
for _, mutate in ipairs({
    function(spec) spec.attacks[1].bounce = 1.1 end,
    function(spec) spec.attacks[1].up_jitter = nil end,
    function(spec) spec.chains.jump.poses = nil end,
    function(spec) spec.death_damage = 0 end,
}) do
    local bad = wired.load("characters/tarbaby/main")
    mutate(bad)
    assert(not pcall(schema.resolve, base, arch, bad, "tarbaby", wired.print))
end
local vore = fields.shalrath
assert(vore["stats.health"] == "400" and vore["chains.attack.9.event"] == "homing")
assert(vore["chains.walk.start_pose"] == "2" and vore["chains.run.start_pose"] == "2")
assert(vore["attacks.1.homing_speed"] == "250" and vore["attacks.1.turn_ms"] == "200")
for _, mutate in ipairs({
    function(spec) spec.attacks[1].turn_ms = 0 end,
    function(spec) spec.attacks[1].homing_speed = nil end,
    function(spec) spec.chains.walk.start_pose = 13 end,
}) do
    local bad = wired.load("characters/shalrath/main")
    mutate(bad)
    assert(not pcall(schema.resolve, base, arch, bad, "shalrath", wired.print))
end
local enforcer = fields.enforcer
assert(enforcer["stats.health"] == "80" and enforcer.drop_cells == "5")
assert(enforcer["attacks.1.kind"] == "laser" and enforcer["attacks.1.forward"] == "600")
for _, i in ipairs({6, 10}) do
    assert(enforcer["chains.shoot." .. i .. ".pose"] == "6")
    assert(enforcer["chains.shoot." .. i .. ".event"] == "laser")
end
for _, mutate in ipairs({
    function(spec) spec.drop_shells = 5 end,
    function(spec) spec.attacks[1].projectile = "../laser.mdl" end,
    function(spec) spec.chains.shoot.events[14] = nil end,
}) do
    local bad = wired.load("characters/enforcer/main")
    mutate(bad)
    assert(not pcall(schema.resolve, base, arch, bad, "enforcer", wired.print))
end
local fish = fields.fish
assert(fish.movement == "swim" and fish["stats.health"] == "25")
assert(fish["chains.run.stride"] == "2" and fish["chains.death.2.event"] == "nonsolid")
for _, i in ipairs({3, 9, 15}) do
    assert(fish["chains.bite." .. i .. ".event"] == "bite")
end
for _, stride in ipairs({0, 4, 19}) do
    local bad = wired.load("characters/fish/main")
    bad.chains.run.stride = stride
    assert(not pcall(schema.resolve, base, arch, bad, "fish", wired.print))
end
local demon = fields.demon
assert(demon["chains.attacka.5.event"] == "strike" and demon["chains.attacka.11.event"] == "strike")
assert(demon["chains.leap.4.event"] == "launch" and demon["attacks.2.land_pose"] == "11")
assert(demon["attacks.2.far_chance"] == "10" and demon.pain_on_attempt == "1")
for _, mutate in ipairs({
    function(t) t.attacks[2].land_pose = 4 end,
    function(t) t.attacks[2].far_chance = 101 end,
    function(t) t.attacks[2].retry_ms = nil end,
    function(t) t.attacks[1].rolls = 2 end,
}) do
    local bad = wired.load("characters/demon/main")
    mutate(bad)
    assert(not pcall(schema.resolve, base, arch, bad, "demon", wired.print))
end
local function resolveWizard(spec)
    return schema.resolve(base, arch, spec, "wizard", wired.print)
end
local wizard = fields.wizard
assert(wizard["chains.magatt.7.pose"] == "5" and wizard["chains.magatt.10.event"] == "recover")
assert(wizard["attacks.1.left_ms"] == "300" and wizard["attacks.1.right_ms"] == "800")
for _, mutate in ipairs({
    function(t) t.chains.magatt.poses[1] = 0 end,
    function(t) table.remove(t.chains.magatt.poses) end,
    function(t) t.attacks[1].right_ms = 300 end,
    function(t) t.attacks[1].projectile = "../w_spike.mdl" end,
}) do
    local bad = wired.load("characters/wizard/main")
    mutate(bad)
    assert(not pcall(resolveWizard, bad))
end
local function resolveZombie(spec)
    return schema.resolve(base, arch, spec, "zombie", wired.print)
end
assert(resolveZombie(wired.load("characters/zombie/main")))
for _, mutate in ipairs({
    function(t) table.remove(t.attacks, 2) end,
    function(t) t.attacks[1].projectile = "../zom_gib.mdl" end,
    function(t) t.knockdown_damage = 60 end,
    function(t) t.chains.paine.events[12] = nil end,
}) do
    local bad = wired.load("characters/zombie/main")
    mutate(bad)
    assert(not pcall(resolveZombie, bad))
end
local function resolveShambler(spec)
    return schema.resolve(base, arch, spec, "shambler", wired.print)
end
assert(resolveShambler(wired.load("characters/shambler/main")))
for _, mutate in ipairs({
    function(t) table.remove(t.attacks, 2) end,
    function(t) t.attacks[4].projectile = "../s_light.mdl" end,
    function(t) t.explosion_percent = 101 end,
    function(t) t.chains.magic.events[6] = "bolt" end,
}) do
    local bad = wired.load("characters/shambler/main")
    mutate(bad)
    assert(not pcall(resolveShambler, bad))
end
local function resolveHell(spec)
    return schema.resolve(base, arch, spec, "hknight", wired.print)
end
assert(resolveHell(wired.load("characters/hknight/main")))
for _, mutate in ipairs({
    function(t) table.remove(t.attacks, 2) end,
    function(t) t.attacks[5].projectile = "progs/../bad.mdl" end,
    function(t) t.attacks[5].near_chance = 101 end,
    function(t) t.attacks[5].min_offset = -181 end,
    function(t) t.gib_head = "../head.mdl" end,
}) do
    local bad = wired.load("characters/hknight/main")
    mutate(bad)
    assert(not pcall(resolveHell, bad))
end
local spec = wired.load("characters/dog/main")
local profile, snapshot = resolve(spec)
assert(profile.clips[4].first == 0 and profile.clips[4].marker == 4)
assert(profile.clips[5].first == 60 and profile.clips[5].marker == 2)
assert(profile.clips[5].pose == 2 and profile.clips[5].fallback == "attack")
assert(snapshot["stats.speed"] == "123" and snapshot["stats.health"] == "25")
assert(#profile.model.parts == 1 and #arch.model.parts == 2 and base.stats.health == 100)
profile.stats.health = 999
assert(snapshot["stats.health"] == "25")
local bot = schema.merge_bot({traits = {a = 1, b = 2}}, {traits = {b = 3}}, {traits = {c = 4}})
assert(bot.traits.a == 1 and bot.traits.b == 3 and bot.traits.c == 4)

assert(soldier["personality.variation"] == "25" and dog["personality.loyalty"] == "85")
local neutral, defaults = resolve({name = "dog", display_name = "Dog"})
assert(defaults["personality.variation"] == "0")
for _, key in ipairs({"courage", "aggression", "discipline", "loyalty", "curiosity", "stability"}) do
    assert(neutral.personality[key] == 50)
end
local extreme = resolve({name = "dog", display_name = "Dog", personality = {courage = 0, variation = 100}})
assert(extreme.personality.courage == 0 and extreme.personality.discipline == 50)
assert(neutral.personality.courage == 50)

for _, mutate in ipairs({
    function(t) t.personality = false end,
    function(t) t.personality.courage = -1 end,
    function(t) t.personality.variation = 101 end,
    function(t) t.personality.loyalty = 0.5 end,
    function(t) t.personality.stability = "50" end,
    function(t) t.clips[4].marker = "fire" end,
    function(t) t.clips[4].chain = "missing" end,
    function(t) t.clips[4].pose = 0 end,
    function(t) t.clips[4].fallback = nil end,
    function(t) t.model.extension = "../mdl" end,
    function(t) t.stats.health = 0 end,
    function(t) t.combat_style = "unknown" end,
    function(t) t.allow_pathfind = 1 end,
    function(t) t.chains.run.events[13] = "late" end,
    function(t) t.chains.run.ai = "typo" end,
    function(t) t.chains.bite.next = "missing" end,
    function(t) t.attacks[1].chain = "missing" end,
    function(t) t.attacks[1].rolls = 0 end,
    function(t) t.attacks[2].min_range = 200 end,
    function(t) t.chains.leap.events[2] = "fire" end,
    function(t) t.drop_shells = -1 end,
    function(t) t.gib_below = 1 end,
    function(t) t.pain_chance = 101 end,
    function(t) t.pain_cooldown_ms = -1 end,
    function(t) t.sounds.pain = "../outside.opus" end,
    function(t) t.bot_eligble = true end,
}) do
    local bad = wired.load("characters/dog/main")
    mutate(bad)
    assert(not pcall(resolve, bad))
end
