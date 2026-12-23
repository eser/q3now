# Character manifests

Each character lives under `apps/q3now/content/characters/<name>/`.

| File | Purpose |
|------|---------|
| `main.lua` | Identity, model, stats, monster actions and sounds |
| `bot/main.lua` | Optional bot traits, aim, chat and decision logic |

`main.lua` is pure data — no Lua knowledge needed. `bot/main.lua` is real Lua code and
is optional. If it is absent, the bot uses `_archetypes/_base/bot/main.lua` as its brain.

---

## 10-minute tutorial: add a new bot

```
# 1. Copy an existing character as a starting point
cp -r apps/q3now/content/characters/visor/  apps/q3now/content/characters/jamie/

# 2. Edit the identity fields in main.lua
#    Change name, display_name, model, head, icon, and sound paths.

# 3. Tune a few traits (see schema below)
#    For a more aggressive bot: raise aggression, lower selfpreservation.
#    For a camper: raise camper, lower jumper.

# 4. Launch the game and add the bot
addbot jamie 3
```

That's it. No `require`, no function calls — just a data file you fill in.

---

## Shared character schema

The client, browser character cook and server resolve `_archetypes/_base/main.lua`,
the selected archetype and the character in that order through
[`_archetypes/_base/schema.lua`](_archetypes/_base/schema.lua).
Individual model, sound and stat fields inherit. Lists, attacks and chain sets
replace the inherited value as a unit. An empty skin list keeps the embedded MDL skin.

```lua
return {
    name = "jamie",
    display_name = "Jamie",
    archetype = "mechanized_male",
    model = { root = "characters/visor/models" },
    stats = { health = 125, speed = 320 },
}
```

## Monsters

See [soldier](soldier/main.lua) and [dog](dog/main.lua) for complete examples.
The server snapshots the public fields at load time. The game reads them with
`trap_GetValue` using `char:<name>:<field>`. Absent fields return false.
Explicit booleans return the strings `0` and `1`.

| Field | Meaning |
|---|---|
| `stats.health`, `stats.speed` | Spawn HP and nominal speed. A positive map or command HP value takes priority. |
| `combat_style` | Tactical preference of `melee`, `ranged` or `mixed`. The legacy `attack` field selects the generic swing or lavaball implementation. |
| `allow_pathfind`, `can_activate`, `movement` | Capabilities available to navigation and Wired Intel. Squad, target and orders belong to each live entity. |
| `attacks.count`, `attacks.1.kind`, `attacks.1.chain` | Ordered attack definitions referencing animation chains. Bot weapon preferences live in `bot/main.lua`. |
| `chains.run.first`, `chains.run.count`, `chains.run.next` | Zero-based MDL start frame, length and successor chain. `hold` keeps the last frame. |
| `chains.run.1.ai`, `chains.run.1.distance`, `chains.shoot.5.event` | One-based step within a chain. Each 100 ms step inherits the chain AI call unless overridden. Omitted distances are zero. |
| `sounds.pain`, `sounds.pain.count`, `sounds.pain.2` | First VFS path, variant count and indexed path. Supported cues are sight, idle, pain, death and attack. |

The spawn path consumes health today. The Q1 frame executor, attack effects and
sound playback are tracked in TASK-41.2, TASK-41.4 and TASK-41.5. A declared
chain alone does not change the current MANIM playback.

## Bot personality

Put the following fields in `bot/main.lua`.

```lua
return {
  traits = {
    aggression       = 0.80,           -- scalar: same at all skill levels
    selfpreservation = 0.25,
    reaction_time    = { 1.00, 0.00 }, -- {low_skill, high_skill}: lerped
    jumper           = { 0.30, 0.70 },
    -- ... (see schema for full key list)
  },

  aim = {
    accuracy         = { 0.25, 0.75 },
    skill            = { 0.35, 0.80 },
    accuracy_railgun = { 0.35, 0.80 },
    -- ... (see schema for full key list)
  },

  chat = {
    insult = 0.20,
    kill   = 0.25,
    -- ... (see schema for full key list)
  },
}
```

### Value formats

| Format | Meaning |
|--------|---------|
| `0.75` | Constant — same at all skill levels |
| `{0.2, 0.8}` | Skill-lerped: `0.2` at skill 0, `0.8` at skill 5 |

All values are `[0, 1]` unless stated otherwise in the schema. The game clamps a
value to the range its code reads, after the skill lerp: `reaction_time` is `[0, 1]`
seconds (BotCheckAttack and the early-aim gate), and `view_maxchange` is a deg/s
cap applied as written, in and out of combat. A value outside the range does
nothing beyond the bound, so state the value the game actually uses.

---

## What lives where

| You want to change... | Edit this file |
|-----------------------|---------------|
| Personality (aggression, camper, reaction time, ...) | `bot/main.lua` → `traits` |
| Aiming accuracy / skill | `bot/main.lua` → `aim` |
| Chat frequency | `bot/main.lua` → `chat` |
| Which weapon the bot prefers | `bot/main.lua` → `pick_weapon` |
| How the bot values items (health, armor, ...) | `bot/main.lua` → `eval_item` |
| High-level combat decisions | `bot/main.lua` → `decide` |

If `bot/main.lua` is absent the bot uses `_archetypes/_base/bot/main.lua`, which gives reasonable
default behavior for any personality you define in `bot/main.lua`.

---

## Personality quick-reference

These are the most impactful traits to tune first:

| Trait | Low | High | Tip |
|-------|-----|------|-----|
| `aggression` | defensive, retreats | rushes enemies | Start here for overall playstyle |
| `selfpreservation` | suicidal berserker | flees when low HP | Pair with aggression |
| `camper` | always moving | holds positions | Raise for defensive bots |
| `alertness` | slow to notice enemies | eagle-eyed | Affects effective "view range" |
| `reaction_time` | slow (1.0s) | instant (0.0s) | Use `{1.0, 0.0}` for normal bots |
| `jumper` | stays on ground | bunny-hops | Raise for agile/mobile feel |
| `firethrottle` | conserves ammo | full-auto | Raise for aggressive fire |

---

## Troubleshooting

**"My change didn't apply"** — Check the server console for `BotLua:` lines. A typo in
a key name produces a loud error with a "did you mean?" suggestion.

**"Bot behavior didn't change"** — Skill matters. `addbot jamie 1` (lowest) vs
`addbot jamie 5` (highest) can look very different if you used `{a, b}` values.

**"Unknown key 'aggresion' (did you mean 'aggression'?)"** — Typo. Fix the key name.

**"Bot is boring"** — Lower `camper` (→ 0.05), raise `aggression` (→ 0.85),
raise `firethrottle` (→ 0.90).

---

See `_archetypes/_base/bot/main.lua` for bot defaults.
