# Shared Q1 walker behaviour (TASK-41.2)

The server drives ground monsters at 10 Hz. Character manifests own the frame
ranges, movement distances and attack events. The renderer samples the frame
pair and clock sent by the server. One failed movement sweep loses that step.
A late frame never replays a burst of damage. Wired Intel arbitration, scripted
orders, urgent retreat and airborne leap ownership still take precedence.

## Reference map

Line numbers refer to quake-rerelease-qc at `634eefa`, under `quakec_mg3`.

| Source | q3now implementation |
| --- | --- |
| monsters.qc 191–228, ai.qc 98–165 and 706–747 | `g_q1_idle.inc` resolves named path corners after spawn, waits on arrival, resumes after combat and stands at a terminal corner. Monsters with no path stay at their posts. |
| ai.qc 282–365, 380–386, 478–549 and 569–654 | `g_behavior.c` checks sight and hostility. Sounds and hits supply observations to investigate. Ambush limits indirect acquisition. Submerged sight uses endpoint contents and can miss an intervening air gap. |
| ai.qc 666–702, monsters/soldier.qc 164–199, monsters/dog.qc dog_pain | `g_q1_idle.inc` selects a pain chain. Signed steps follow the forward or backward manifest override and retain facing. Critical retreat can cancel a stagger. |
| ai.qc 919–951 and 962–1026 | `g_q1_walk.inc` uses walk-only Detour corners on the player mesh, then sweeps the actual hull and checks floor support. |
| fight.qc 76–147, 153–179 and 254–304, subs.qc 435–454 | `g_q1_attack.inc` owns CheckAttack, charge, face and refire. Refire also checks friendly obstruction. |

BHV6 saves the patrol and pain cursors. Earlier behaviour records start with
empty cursors. ENT2 keeps collision state, squad and attack and movement modes
in console and campaign saves. Legacy ENTS console saves did not record the
collision fields. Loading them cannot recover the missing data.

## Compatibility decisions

The version references below identify the compatibility cases in TASK-41.2.
These decisions apply to map walkers. Species-specific mechanics and platform
behaviour have separate acceptance tests.

| Reference and case | Decision |
| --- | --- |
| Ironwail 0.6.0 random | Use the existing nonzero Q1_Roll for attack and pain selection. Do not change the global RNG. |
| QuakeSpasm 0.97.0 and Ironwail 0.7.0 nomonsters | Use the latched cheat `g_suppressMonsters 1` before map load. Keep campaign geometry and exclude Q1 map monsters. |
| QuakeSpasm 0.97.0 SV_PushMove | Keep G_MoverPush and its linked solid pusher. Recheck occupancy during playback. |
| QuakeSpasm 0.93.1 button crushing and Ironwail 0.6.0 elevator stutter | Decline a second pusher implementation in the walker. Retain shared mover rollback and floor entity tracking. TASK-41.6 owns platform and button ride tests. |
| QuakeSpasm 0.93.0 and 0.85.4 SV_TouchLinks | Do not run a recursive touch dispatcher for patrols. Test one corner box per decision, including cycles. |
| QuakeSpasm 0.96.2 large entities | Keep SV_LinkEntity's lastCluster overflow path. Boss-specific hull verification belongs to TASK-41.7. |
| QuakeSpasm 0.93.0 empty vector keys | Keep WiredMetadata_Parse, which rejects partial or nonfinite origin and angle vectors before assignment. |
| FTEQW server/sv_phys.c multiplethinks | Decline catch-up loops. Consume at most one attack event per decision. |
| FTEQW server/sv_phys.c droptofloorstartsolid | Prefer Q1_ClearSpawnHull seam offsets and a bounded hull retry. A point trace could accept a location too small for the actor. |
| FTEQW server/sv_phys.c stepdown and trappedwithin | Require a supported step down within step height. Reject movement from solid and check again during playback. |
| FTEQW common/pr_bgcmd.c setmodelrealbox | Keep manifest hulls instead of deriving collision bounds from visual poses. |
| FTEQW server/sv_phys.c noairborncorpse and common/pr_bgcmd.c blowupfallenzombies | Decline global corpse rules. Leave death variants and zombie revival to the individual monster tasks. |
| FTEQW common/pr_bgcmd.c findradiusdistancetobox and honest_tracelines | Keep existing radius semantics. Use actual eye and shot traces for target visibility and obstruction. |

## Verification

Build the Release game modules and packs. Run `python3 tests/q1-campaign-doors.py`
with a local Q1 import. The E1M1 stress probe times 1,200 server frames of
25 ms each. Overlap checks run outside the timer. The save test removes the
guard after writing the file and requires its collision hull and the next
recoil step after loading.

For both builds run `tests/nav-trace-gate.sh` in `NAV_MODE=playthrough` with
`NAV_MAP=e1m1`, `NAV_SEED=1337`, `NAV_PLAY_WAIT=6000` and each of
`NAV_PLAY_ORDER=0` (autonomous) and `1` (exit command). Use isolated
install roots containing the system pack and the corresponding gamesv module.
Keep stdout as before-0.log, before-1.log, after-0.log and after-1.log.
Run `python3 tests/q1-monster-routes.py before after` from the repo root,
using the paths to those prefixes. The original scratch route.py was not
available. Both baselines reached the last step of TASK-5.9, so the test
requires an actual exit in all four logs. Straight-line distance alone can
mistake a dead end above the exit for progress.

On macOS put the following executable script named `server` beside `Contents/`
and `system/` in each private test root. Set `Q3CONTENT` to the directory
containing the imported `base/pax01.sw3z`. Keep the installed bundle intact.

```sh
#!/bin/sh
exec "$Q3DIR/Contents/MacOS/wired-headless" \
  +set fs_basepath "$Q3DIR" +set fs_installpath "$Q3DIR" \
  +set com_automated 1 +set com_noHardReboot 1 +set net_ip 127.0.0.1 \
  +set s_volume 0 +set vm_game 0 "$@"
```

With `before` and `after` staged under `build/routes/`, run from the repo root.

```sh
export NAV_MODE=playthrough NAV_MAP=e1m1 NAV_SEED=1337 NAV_G_SKILL=3 NAV_PLAY_WAIT=6000
for version in before after; do
  export Q3DIR="$PWD/build/routes/$version"
  for order in 0 1; do
    NAV_PLAY_ORDER=$order bash tests/nav-trace-gate.sh "$Q3DIR/server" \
      >"$Q3DIR-$order.log" 2>&1 || exit 1
  done
done
python3 tests/q1-monster-routes.py build/routes/before build/routes/after
```

## Soldier and Dog (TASK-41.4 and TASK-41.5)

The Q1 source references below use the same revision as the table above.

- Soldier fires on shoot frame 5 and checks Nightmare refire on frame 7.
  Pain A uses the first pain voice. B and C use the second. Both death
  chains keep the hull until frame 3, 200 ms after the killing hit.
  The alternate death moves backward by 5, 13, 3 and 4 units on frames
  2, 4, 5 and 6 if the walker hull clears the path (soldier.qc 164–268).
- The Soldier manifest requests the classic five shells via `drop_shells`.
  The rerelease removed this drop at soldier.qc 223 and 236. Omit the
  field for that behaviour. The nonsolid event spawns a dropped ammo item
  with a two-minute lifetime. It uses the shells model, grants no shotgun
  and respects the ammo cap without applying the ordinary box minimum.
- Dog charges on each bite frame and bites on frame 4. A leap launches on
  frame 2 at 300 units/s forward and 200 up. On landing, a supported dog
  returns to decisions after 100 ms. An unsupported lip restarts the
  windup only if the action is still active. Both death variants release
  the hull immediately (dog.qc 62–120, 162–192 and 218–271).
- Both use the first walk/run frame's idle sound event with 20% probability.
  Health below −35 uses q3now's existing gib effect without dropping ammo.
  Ordinary corpses retain q3now's two-second cleanup. MDL uses the exact
  source frames. A rig without a matching variant can use its bound clip
  for the same action.

The campaign probe checks both variants, the gib boundary, the real ammo
pickup and a save on Soldier's second death frame. Loading must fire the
drop exactly once. Run `python3 tests/monster-poses.py` for Metal and Vulkan
attack timing. Inspect movement in a live E1M1 client separately.

## Platforms and buttons (TASK-41.6)

The shared binary mover carries a map monster before its first navigation
goal. During a walking step it translates both the linked hull and the
trajectory base. A failed push restores their separate positions, the
ground entity and any client origin and yaw change before dispatching the
blocked callback. Fixed monsters keep their authored anchors.

- Only a living player in the lift shaft starts a ride from the bottom or
  delays departure at the top. The low trigger covers just the lowest
  eight units. A targeted lift waits at the top for its first use.
  A blocked lift deals one point of damage and reverses (plats.qc 36–144).
- A monster can ride a floor button without pressing it by touch. A
  shootable button accepts monster damage. The button resets its texture
  and can activate again as soon as it starts returning. An obstruction
  pauses its return without crush damage (buttons.qc 33–90).
- A normal returning door damages its blocker and reverses. A train
  applies its configured damage at most once per half second. Neither
  handler deletes a monster (doors.qc 55 and plats.qc 238–244).

Run `python3 tests/q1-campaign-doors.py` with the local campaign data.
The E1M1 probe reloads a save before riding lift `*7` at x = −544 and
y = 2645.4. In `build/q1-movers.log`, modes 0, 1 and 2 cover the player,
an idle Soldier and a Soldier taking a step. Each must complete 152 units up
and 152 units down without drift, obstruction or damage. The
probe then adds a ceiling to force a reversal and reuses the inline brush
for controlled button, targeted lift, door and train cases.

## Bot and campaign regression tests (TASK-41)

Run `python3 tests/q1-match.py` on macOS arm64 after building the native
client, Metal renderer, headless server and `make package-q3now` with Ninja.
Set `WIRED_CONTENT_ROOT` to the local profile containing `base/pax01.sw3z`
and cooked materials. Pass `arena6` or `e1m1` to run one case. The runner
links an observer into a temporary gamesv module and samples every 100 ms.

- Arena6 requests four bots during a cold Recast bake. All four must join,
  move, acquire opponents and hit them. Telefrags do not count as combat
  kills. Warmup is disabled so the queued map restart cannot block the test.
- E1M1 warms the mesh in a private profile and starts a muted Metal listen
  server with a local player and Visor. The script uses ordinary movement
  and fire commands and places both actors near the first Soldier. It
  checks simultaneous proximity, monster reactions and bot combat. This
  is free-for-all with campaign encounters enabled. The bot can also
  attack the player. The test does not cover physical controls or co-op.

## Monster jump triggers (TASK-41)

The reference is `quakec/triggers.qc` lines 661–696 at `634eefa`.
A live ground monster touching the brush takes the horizontal velocity
from its angle and speed, even during a leap. Only ground contact sets
vertical speed and clears support. Zero speed and height each default
to 200 units per second. An omitted angle points along +X. Players,
bots, fixed actors, swimmers and flyers ignore the brush.

`g_q1_jump.inc` evaluates one directed jump per route. It compares two
walk-only Detour legs plus the launch-to-landing distance and a 32-unit
penalty against the walking route. The planner sweeps the actor hull at
50 ms intervals for up to two seconds and rejects obstructed arcs,
unsupported landings, lava and slime. It only caches the approach.
Actual contact starts flight, including when no mesh is available.
The server sweeps each frame and replans from the actual landing.
Cancelling movement in flight preserves gravity. Map jumps cannot
inflict leap attack damage on their own.

Run `python3 tests/q1-campaign-doors.py` after packaging. E1M6 reuses
brush `*83` on a flat test floor for velocity, wall, interruption and
landing checks. With a locally imported `base/maps/e3m4.bsp` under
`WIRED_CONTENT_ROOT`, the suite also walks a Soldier into the original
`*29` brush and checks the new corridor on the lower gallery.

## Knight (TASK-41.7)

The Knight uses the common walker, attack executor and corpse logic.
Its Lua manifest owns the frame numbers, step distances, sounds, damage
rolls, pain selection, cooldown and gib threshold. The local model and six
sounds come from the player's imported Q1 data.

| Chain | MDL frames | Server events |
| --- | --- | --- |
| Swing | 42–51 | Sword 1 at start, strike on steps 6–8 |
| Running slash | 17–27 | One of two sword sounds at start, strike on steps 5–9 |
| Pain | 28–30 or 31–41 | 85% short, one second before another pain reaction |
| Death | 76–85 or 86–96 | Release the hull on step 3. Gib only below −40 HP. |

In melee range, the Knight selects the running slash at an eye distance
of 80 units or more. The sideways steps aim 30 units to the left of the
target while keeping the body facing it. Each contact checks a 60-unit
radius and rolls damage separately. q3now also applies its damage visibility
check to the stationary attack, so a wall can stop a committed swing.
The last MDL pose of `attackb` is unused in the source sequence.
See `fight.qc` (knight_attack, ai_charge_side, ai_melee and ai_melee_side)
and `monsters/knight.qc` (knight_runatk1 and knight_atk1).

The server keeps saved action IDs 1–5 stable and uses 6 and 7 for the two
sword chains. Each character shares 1,536 frame slots across its attacks,
with a maximum of 512 per chain. The server rebuilds the offsets after load.
The campaign test saves and restores the behaviour slot just after the
first hit and checks the remaining contacts. Run `python3 tests/monster-poses.py`
to compare the 21 rendered poses and server events on Metal and Vulkan.

## Hell Knight (TASK-41.7)

The demo profile lacks the Hell Knight model. With the launcher built from
this checkout, run the following command against your own Quake installation.

```sh
q3now-launcher assets import-q1 /path/to/id1/PAK1.PAK
```

The launcher writes `base/pax05.sw3z` in the active profile. This package
is reserved for the local import. Repeating the command replaces it after
all entries pass validation and conversion. Restart the game to mount it.
Keep this package private and out of release archives.

The allowlist includes the body (166 MDL frames), severed head, spike and
seven WAV sounds converted to Opus. The impact sound already ships in
the player's demo import. The command does not install maps. Without
the body, the server logs a warning and skips the map entity.

`monster_hell_knight` resolves to `characters/hknight/main.lua`. The actor
starts with 250 HP. The following steps are one-based and last 100 ms each.
The server uses the active chains from `monsters/hknight.qc` and attack
selection from `fight.qc`. The dormant magic A/B and looping charge B
animations remain unused.

| Chain | MDL frames | Server events |
| --- | --- | --- |
| Slice | 112–121 | Strike on steps 5–9 |
| Smash | 122–132 | Strike on steps 5–9 |
| Combo | 133–154 | Strike on steps 4–6, 10–12 and 17–19 |
| Charge | 63–78 | Strike on steps 6–11 |
| Magic C | 155–165 | Aim for five steps and fire on steps 6–11 |
| Pain | 37–41 | One second cooldown, guaranteed flinch after five seconds off cooldown |
| Death | 42–53 or 54–62 | Release the hull on step 3. Gib below −40 HP. |

The map shares one melee rotation across Hell Knights. A committed swing
advances the rotation. Scoring a possible attack leaves it unchanged.
Each strike checks 60 units of reach. A running Hell Knight can charge
a visible target at least 80 units away with at most 20 units of elevation
difference. Charge sets a two-second ranged cooldown. A volley aims each
spike separately with yaw offsets of −12°, −6°, 0°, 6°, 12° and 18°.
The normal spike travels at 300 units per second and inflicts 9 damage.
The implementation uses the shared q3now collision and damage paths.
Rerelease-only infected and Bloody Nightmare variants are outside this profile.

After `make package-q3now`, run `python3 tests/q1-campaign-doors.py` to
check melee rotation, charge, projectile impacts, mid-volley slot restore,
pain and death. Without the import the test checks the missing-body guard.
Run `python3 tests/monster-poses.py` with the import to compare all 21
slice and volley poses and server events on Metal and Vulkan.

## Ogre (TASK-41.7)

Both `monster_ogre` and `monster_ogre_marksman` bind to the same 200 HP
walker. The demo import supplies the MDL and the Ogre sounds. The client
also registers the q3now grenade model when an Ogre throws on a map
without a grenade launcher pickup.

The reference is `monsters/ogre.qc`, `fight.qc` (OgreCheckAttack),
`weapons.qc` (W_FireGrenade and GrenadeTouch) and `combat.qc` (T_RadiusDamage).
The server uses the classic ammo drop. The rerelease branch removed it.
Rocket Ogres and Bloody Nightmare volleys are outside this profile.

| Chain | MDL frames | Events at 10 Hz |
| --- | --- | --- |
| Stand, walk, run | 0–8, 9–24, 25–32 | Idle on stand 5 or walk 3, drag on walk 6, running voice on run 1 |
| Swing | 33–46 | Start the saw on step 1. Cut on steps 5–11 with up to 25° of yaw per cut. |
| Smash | 47–60 | Start the saw on step 1. Cut on steps 6–11 and add up to 200 ms of recovery. |
| Throw | 61–66 | Play 61, 62, 62, 63, 64, 65, 66. Launch on pose 63 at 300 ms. |
| Pain | 67–71, 72–74, 75–80, 81–96, 97–111 | Select with weights 25, 25, 25, 13, 12. The last two stagger backward and double the cooldown to two seconds. |
| Death | 112–125, 126–135 | Release the hull and drop two rockets on step 3. Gib only below −80 HP. |

Within 120 units the Ogre can choose either saw attack even during grenade
cooldown. Each cut checks visibility, attempts an additional ten-unit
lunge and checks a 100-unit reach. Damage uses three independent rolls
scaled by four and the game's integer damage rules. The unused pull poses
remain outside the attack selection.

On a clear line below 1,000 units the ranged attack sets a one-to-three
second cooldown. OgreCheckAttack computes a near or mid chance but never
tests it. The grenade starts at the Ogre's origin. The server scales the
normalized aim by 600 and replaces vertical speed with 200. It uses the
shared grenade bounce and gravity simulation with a 2.5 second fuse.
Actor contact and fuse expiry share a single explosion. Damage starts at
40 and falls by one point per two units from the target's centre. The
thrower takes half damage. Player grenades retain their own rules.

Run `python3 tests/q1-campaign-doors.py` after `make package-q3now` for
the E1M1 combat, bounce, ammo, pain and restore checks. A full campaign
reload during the throw must preserve the grenade, owner and fuse. Run
`python3 tests/monster-poses.py` for the 34 attack poses per renderer.
The last three four-bit action IDs (13–15) belong to the two saw
attacks and the throw.

## Shambler (TASK-41.7)

Use the base game in `quake-rerelease-qc` at `634eefa`, under `quakec/`.
The references are `monsters/shambler.qc`, `ShamCheckAttack` in `fight.qc`,
`LightningDamage` in `weapons.qc` and the radius damage rule in `combat.qc`.
The expansion-specific Nightmare melee counter in `quakec_mg3` is outside
this profile. The Lua character owns the gait distances, events, clips,
sounds, damage, reach and timing. The shared walker handles hull sweeps.

| Chain | Zero-based MDL frames | Contact after start | Damage |
| --- | --- | --- | --- |
| smash | 35–46 | 900 ms | Three rolls × 40 |
| swingr | 47–55 | 600 ms | Three rolls × 20 |
| swingl | 56–64 | 600 ms | Three rolls × 20 |
| magic | 65–70, 73–76 | 700, 800 and 900 ms | 10 per pulse |

At full health (600 HP) the first melee choice is always smash. A wounded
Shambler chooses smash, right or left with probabilities of 40%, 30% and
30%. Each claw can chain immediately into the opposite swing with a 50%
chance. Melee takes priority inside 120 units even during missile cooldown.
Contact requires a clear path and a target within 100 units. The shared
damage path uses whole hit points and checks obstructions for both claws.

Lightning requires a clear eye trace within 600 units and has a 2–4 second
cooldown from commitment. The third pose holds for an extra 200 ms.
The first pulse jumps over magic7 and magic8. Each pulse aims again and
clips the beam against the world. The centre trace and two parallel traces
16 units to either side can hit each victim once per pulse. Squad safety
still applies. A stagger, death or lost target clears the charge effect.
Pain probability is damage divided by 400 with a two-second stagger
cooldown. Explosions deal half damage. Death releases the hull on frame
three and gibbing requires health strictly below −60.

The launcher imports `progs/s_light.mdl` and `progs/h_shams.mdl` from the
player's local PAK0 into pax01. Reimport with the updated launcher to
enable both models on an older installation. The charge light and the
existing q3now lightning beam work without the extra models. The hand
effect follows the creature transform and uses its three authored poses.
No additional server entity needs to survive a save or an interruption.

Action IDs 16–19 use the high bit of the serialized kind byte as a tag.
The remaining seven bits hold the ID. Existing versioned IDs 1–15 and
legacy untagged saves retain their decoding. The four-byte slot still
holds the target and next frame. Saving after magic6 must resume at magic9.

After `make package-q3now`, run `python3 tests/q1-campaign-doors.py` for
the isolated E1M1 combat probe, including the mid-volley campaign reload,
blocked shots, interruption, sound events and death boundaries. Run
`python3 tests/monster-poses.py` to compare all 40 attack poses and server
events on Metal and Vulkan. The local demo census at `g_skill 3` is zero
in E1M3, one each in E1M5, E1M6 and E1M8, and twelve in E1M7.

## Zombie (TASK-41.7)

The reference is the base game at `quake-rerelease-qc` revision `634eefa`,
under `quakec/`. Follow the executable checks in `monsters/zombie.qc`
where the comments disagree with them. See also `fight.qc` for missile
selection and `player.qc` for fragment velocity.

| Damage in one hit | Result |
| --- | --- |
| 1–8 | No flinch |
| 9–24 | One of four flinches, subject to the follow-up rule below |
| 25–59 | Fall and get back up |
| 60 or more | Gib immediately |

Surviving hits restore 60 HP. A medium hit during a flinch opens a
three-second window. A further medium hit after the flinch ends but
before the window expires knocks the Zombie down. A hit during the long
fall or rise cannot restart the timer. Shotguns collect pellets per victim
within one blast. Separate blasts in the same server frame stay independent.

The 30-step paine sequence releases the hull at step 10. Step 11 adds
five seconds to the normal tick. At 6.1 seconds step 12 checks occupancy
and floor support before restoring solidity. A blocked Zombie returns
to step 11 on the next tick. A prone Zombie remains vulnerable to blast
damage. Only death advances the kill count. Crucified Zombies stay fixed
and cycle their six poses without participating in combat.

| Throw | Chance after selection | Release | Zero-based MDL poses |
| --- | --- | --- | --- |
| atta | 30% | 1,200 ms | 52–64 |
| attb | 30% | 1,300 ms | 65–77, then 77 again |
| attc | 40% | 1,100 ms | 79–90 |

The shared missile simulation starts each chunk at its authored hand
offset, scales the aim vector by 600 and sets vertical speed to 200.
A direct hit deals 10 damage. A miss stops rotation and horizontal motion.
The chunk disappears on the next contact or after 2.5 seconds.

Reimport local PAK0 with the updated launcher to get `progs/zom_gib.mdl`,
`progs/h_zombie.mdl` and `progs/gib1.mdl` through `progs/gib3.mdl`.
Older installations use q3now fragment models. The client launches a head
and three pieces using the existing fragment physics and blood settings.

Run `make package-q3now`, then `python3 tests/q1-campaign-doors.py` for
the E1M1 combat probe, including full campaign reloads while prone and
mid-throw. Run `python3 tests/monster-poses.py` for 38 distinct throwing
poses, the repeated release tick and all 30 fall and rise poses per
renderer. The local PAK0 episode census at `g_skill 3` is 32 in E1M3,
five in E1M6 and eight in E1M7.

## Wizard / Scrag (TASK-41.7)

Use the base game in `quake-rerelease-qc` revision `634eefa`, especially
`quakec/monsters/scrag.qc` and `quakec/ai.qc`. The character manifest
sets health, clips, movement distances, sounds and projectile parameters.

- Hover and patrol use the first eight hover poses. At close range the
  Wizard faces its target and slides eight units per 100 ms, reversing
  on obstruction. Pursuit uses fourteen fly poses at sixteen units per
  tick. Each step adjusts height by up to eight units toward a position
  30–40 units above the player. A blocked climb or descent retries level
  flight. A hidden target leaves a last observed position to investigate.
- A clear shot has a 90%, 60% or 20% chance at melee, near or middle
  range. The ten attack ticks use MDL frames 29–34 then 33–30.
  `WIRED_NEXT_POSE` marks a clip-relative destination in `torsoAnim`
  so the client interpolates backward on the return stroke. The last
  tick starts a two-second cooldown.
- Two saved timers retain launch points on opposite sides of the caster.
  Each aims at the target when it fires, at 300 and 800 ms respectively.
  A spike travels at 600 units/s and deals nine damage. A flinch can
  interrupt the pose sequence while both timers continue. Death prevents
  pending shots. A normal death falls under gravity and releases body
  collision on frame three. Health below −40 produces a head and three
  copies of the second gib model.

Reimport local PAK0 with the updated launcher for `progs/w_spike.mdl`,
`progs/h_wizard.mdl` and the converted `sound/player/udeath.opus`.
Keep the originals and generated packages private.

Run `make package-q3now` and `python3 tests/q1-campaign-doors.py` for
E1M1 flight, impact, interruption, death and a campaign reload between
shots. `python3 tests/monster-poses.py` checks the ten pose transitions
and both spike times on Metal and Vulkan. At `g_skill 3` the local demo
has five Wizards in E1M3, ten in E1M4, four in E1M5, three in E1M6 and
seven in E1M8.

## Demon / Fiend (TASK-41.7)

The map name `monster_demon1` resolves to the `demon` character. The base
game reference is `quakec/monsters/fiend.qc` at `quake-rerelease-qc`
revision `634eefa`. The manifest defines the 300 HP hull, thirteen idle
poses, eight walk steps, six run steps, both attacks and their sounds.

- Melee takes precedence. On ticks 5 and 11 of the fifteen-pose
  `attacka` chain, the Fiend lunges another 12 units and checks reach
  (100 units) and line of damage again. Each hit rolls 10 + 5 × random.
  A hit sends an `EV_Q1_MEAT_SPRAY` event with opposite lateral velocities
  for the two claws. The client handles the one-second bounce and respects
  the blood setting. Keep gamecl and gamesv together for the added event.
- The Dog and Fiend share the hull sweep, target ownership and saved
  leap cursor. The Fiend checks vertical overlap with the middle half of
  the target and at least 100 horizontal units of separation. Beyond 200
  units it has a 10% chance to commit. On leap4 it launches at 600 units/s
  forward and 250 upward. Contact above 400 units/s deals 40 + 10 × random
  once per launch. The damage flag survives a campaign reload.
- A supported landing schedules leap11 and leap12, skipping any remaining
  airborne poses. A ledge without support restarts the windup. After three
  seconds on leap10 the Fiend retries if still airborne. Pain cannot
  interrupt flight. On the ground the one-second pain cooldown starts
  even when the damage / 200 flinch roll fails.
- Death releases the hull on the sixth of nine frames. A midair death
  retains velocity. Below −80 HP the head and three gib1 pieces replace
  the death sequence. Reimport local PAK0 for `progs/h_demon.mdl`.
  The claw effect shares `progs/zom_gib.mdl` with the Zombie.

After `make package-q3now`, run `python3 tests/q1-campaign-doors.py` for
the E1M1 combat and save probes and `python3 tests/monster-poses.py` for
Metal and Vulkan. The short test lane produces a hit at 440 ms between
two pose ticks, then landing poses at 820 and 920 ms. Physics resolves the impact
independently of the pose clock. The PAK0 census at `g_skill 3`
is one Fiend in E1M2, two in E1M3, five in E1M5 and one in E1M6.

## Fish / Rotfish (TASK-41.7)

The reference is `quakec/monsters/rotfish.qc` and `swimmonster_start_go`
in `quakec/monsters.qc` at `quake-rerelease-qc` revision `634eefa`.
The map entity `monster_fish` binds to the `fish` character. Its body
has 66 MDL poses and its eye sits 10 units above the origin.

Run the updated launcher's `assets import-q1 /path/to/id1/PAK1.PAK`
command to refresh the private `base/pax05.sw3z` package. The import keeps
the Hell Knight entries and adds the Fish body and three sounds (idle,
bite and death). Maps stay in the original installation. A profile with
no Fish model skips the spawn before incrementing the monster count.

- The shared flight and swimming code sweeps the hull and tries a level
  step when vertical adjustment fails. A swimmer's origin must stay in
  water. Patrol advances eight units per tick through all 18 swim poses.
  Pursuit advances twelve units and visits swim1, swim3 through swim17.
  On the first pursuit pose the idle sound has a 50% chance to play.
- The 18-tick attack advances ten units per charge tick. Ticks 3, 9 and
  15 check reach again. Within 60 units a bite plays its sound and rolls
  two random values scaled by three. A miss is silent. The game uses
  its shared integer melee damage rule with a minimum of one on contact.
- Pain starts a nine-pose recoil. The last eight ticks each retreat six
  units. Even overkill plays all 21 death poses and releases collision
  on death2. The normal spawn and death paths each update their own
  counter once. The animation never updates campaign totals.

Run `make package-q3now`, then `python3 tests/q1-campaign-doors.py` and
`python3 tests/monster-poses.py` with `WIRED_CONTENT_ROOT` pointing to the
profile that contains `base/`. The E1M1 pool tests surface limits, sight,
patrol, pursuit, bite timing, a campaign reload after the first hit,
recoil and kill accounting. Metal and Vulkan record the attack at 200,
800 and 1400 ms. The local PAK1 census at `g_skill 3` is six in E2M3,
three in E3M4, nine in E4M4, four in E4M5, two in E4M6, eight in E4M7
and five in END.

## Enforcer (TASK-41.7)

The reference is the base game at `quake-rerelease-qc` revision `634eefa`,
particularly `quakec/monsters/enforcer.qc`, `CheckAttack` and
`SUB_CheckRefire`. Run `q3now-launcher assets import-q1 /path/to/id1/PAK1.PAK`
with the rebuilt launcher to refresh the private `base/pax05.sw3z`.
It imports the 102-pose body, head, laser and ten sounds alongside Hell
Knight and Fish. Without the body, map loading skips the Enforcer before
counting it. No retail data belongs in the repository or release package.

- The character starts with 80 health. Its walk and run loops use the
  distances in the Lua manifest. Attack chances at melee, near and mid
  range are 90%, 40% and 10%. The cooldown ranges from zero to two seconds.
- The 14 ticks use attack poses 1 through 8, then 5 through 10. The two
  visits to pose 6 launch independent bolts at 500 and 900 ms. Each bolt
  starts 30 units forward, 8.5 right and 16 up, aims parallel to the line
  between the two origins and travels 600 units per second for up to five
  seconds. A hit deals 15 direct damage. Nightmare permits one repeat
  when the target remains visible at the end of the sequence.
- One roll selects the pain sound and one of four reactions with weights
  20/20/30/30. Both normal deaths release collision and drop five cells
  on the third pose. Below −35 health the Enforcer gibs without a pack.

Use the Fish test commands above. The E1M1 probe checks a campaign reload
with the first laser in flight, a wall interrupting the second shot,
refire, pain, death and ammo pickup. The client probe compares all 14
poses and both flashes on Metal and Vulkan. With the local retail maps
at `g_skill 3`, E2M1, E3M1 and E4M1 spawned 17, 17 and 14 Enforcers.

## Shalrath / Vore (TASK-41.7)

The reference is the base game in `quakec/monsters/vore.qc` at
`quake-rerelease-qc` revision `634eefa`. Refresh the private package using
`q3now-launcher assets import-q1 /path/to/id1/PAK1.PAK`. The launcher adds
the 35-pose body, severed head, spinning spike and six sounds to
`base/pax05.sw3z`. The explosion sound comes from the existing PAK0
import. A profile without the body skips the map spawn.

- The 400-health walker stands on walk1. Both movement loops begin on
  walk2 and cover 35 units in 12 ticks. The first moving pose has a 20%
  chance to play the idle voice. Pain occupies five poses with a three
  second cooldown. Death immediately releases collision and plays seven
  poses. Health below −90 triggers gibs.
- The 11-pose attack starts with a warning. At 800 ms the ninth pose
  launches a spike ten units above the origin at speed 400. Its initial
  direction points from the shooter's origin to ten units above the
  target. The first turn takes place after two milliseconds per unit
  of initial separation, with a 100 ms minimum. Subsequent turns occur
  every 200 ms at speed 250. The projectile tracks the original enemy
  even after the shooter dies. A dead target cancels the next turn and
  removes the projectile without an explosion.
- Contact deals 40 base splash damage with one point of falloff per
  two units from the blast to the victim's centre. Only a direct hit
  on a Zombie adds 110 damage before the blast. The client uses the
  imported spike, a purple trail and the shared explosion sprite.

Use the Fish test commands above. The E1M1 probe checks patrol distances,
a campaign reload before the first turn, a sidestep, shooter and target
death, Zombie interception, pain and the gib threshold. The Metal and
Vulkan probes compare the attack poses, sounds and flash. At `g_skill 3`
the expected map populations are E2M6 (2), E3M6 (8), E3M7 (2), E4M2 (3),
E4M5 (4), E4M6 (8), E4M7 (8), E4M8 (2) and END (6).

## Tarbaby / Spawn (TASK-41.7)

The base-game reference is `quakec/monsters/spawn.qc` at
`quake-rerelease-qc` revision `634eefa`. Run the rebuilt launcher's
`assets import-q1 /path/to/id1/PAK1.PAK` command to add the 61-pose body
and four blob sounds to the private `base/pax05.sw3z`. A profile without
the model skips the map spawn.

- Tarbaby has 80 health and no pain animation. The first ten poses of
  each walk and run cycle turn in place. The remaining fifteen each
  advance two units. Both melee and missile attacks start the same jump.
- Four facing poses precede takeoff on jump5 at 400 ms. The launch adds
  one unit of height and sets forward speed to 600 and vertical speed
  to 200–350. After jump6, four flight poses repeat. The fourth fly4
  immediately executes jump5 if the monster has yet to land.
- The swept hull retains half the normal speed on rebound. Contact
  above 400 units per second rolls 10 + 10 × random damage against
  damageable entities of another type. A supported landing disarms
  contact damage and restarts the windup after 100 ms.
- Even overkill displays the final pose for 100 ms before a single
  120-point blast. Damage falls by one point per two units. The effect
  starts eight units behind the direction of travel. Wired approximates
  the two dark particle colours with local puffs and plays the imported
  death sound at the blast origin.

Use the Fish test commands above. E1M1 covers flight and death saves,
friendly contact, rebound, landing, extended flight and overkill.
The Metal and Vulkan probes check nine jump and flight poses, a 520 ms
contact in the test lane, the delayed death and a burst screenshot.
At `g_skill 3` the map counts are E4M3 (4), E4M5 (13), E4M6 (26)
and E4M7 (11).

## Chthon on E1M7

The encounter follows base QuakeC at `634eefa`, especially
`quakec/monsters/chthon.qc` and `T_MissileTouch`. Rebuild the launcher's
`pax01.sw3z` from the player's Quake PAK0 for `progs/end1.mdl` and
`progs/lavaball.mdl`. Neither model requires PAK1.

The rune fires t4 to reveal the stationary boss. Its Lua manifest drives
17 rise poses and a repeating 23-frame attack at 10 Hz. The right and left
hands fire on steps 9 and 20. Hard and Nightmare lead the target in the
horizontal plane. A direct hit excludes that victim from the radius blast.

The t14 event requires both electrodes to be stationary at the same height.
Only the lowered pair hurts Chthon. The movers return after one second.
Easy needs one strike and the other skills need three. Shock B repeats
poses 90–93 after 90–95. Shock C leads into the sinking animation and the
last death step fires t10 to open the exit via t9. The pickup handles the
E1M7 encounter only. Persistent rune state for the hub is separate.

Run `python3 tests/q1-campaign-doors.py` to exercise all four skills,
including a save during the fatal shock. The probe touches the rune and
calls the electrode and lightning use callbacks directly.
`python3 tests/monster-poses.py` compares the Metal and Vulkan timelines
and captures the rise, throws, shocks and death. The lava splash uses
Wired particles to approximate the Quake palette effect.

## Old One on END

The source is the base game at `634eefa`, in `quakec/monsters/shub.qc`,
`plats.qc` and `triggers.qc`. Shub-Niggurath has 40,000 health and no
pain reaction, attacks or pursuit. Normal hits reduce health. A player
arriving inside her hull deals 50,000 damage through the telefrag path.

On END the first trigger starts the non-solid teleport train. It uses
the Q1 train controller and the map's path corners. The player portal
samples the marker trajectory at touch time. Missing the window sends
the player to the current marker position without starting the finale.

The finale removes the train and moves the players to the map's
intermission camera. The idle loop continues through the teleport cue
at one second. At three seconds the 10 Hz shake starts. The Lua manifest
repeats shake1–15 three times, then plays shake16–20. The last step
emits 50 fragments when blood and gibs are enabled. The model contains
an unused shake21. A shared client fade follows the lightstyle letters
across the whole view. It approximates Quake's lighting on renderers
with baked style zero. The classic ending holds the camera with a short
q3now epilogue. It does not start the rerelease credits or a CD track.

### Local verification

- Rebuild the launcher's PAK0 import for `progs/player.mdl` (the final
  stand-in). Run `q3now-launcher assets import-q1 /path/to/id1/PAK1.PAK`
  to refresh the optional `pax05.sw3z` with the boss, marker and sounds.
  The importer deliberately excludes maps.
- Set `WIRED_CONTENT_ROOT` to a private profile containing the local
  packages and the player's own `base/maps/end.bsp`. Run
  `python3 tests/q1-campaign-doors.py`. The END probe enters the trigger
  volumes, saves and resumes the moving train, compares a miss and a
  successful telefrag, then checks the camera, light sequence and burst.
- `python3 tests/monster-poses.py` packages that BSP as the single member
  `maps/end.bsp` in a temporary PK3. For Release, run `projectCookMaterials`
  with a Debug client on END from a PK3 containing the same member and
  retain its products in the profile's `base/materials/cooked`. A loose
  BSP's resource identity includes the absolute path, so moving it between
  temporary test roots invalidates the catalog. The test compares server
  timelines and client poses on Metal and Vulkan and captures the finale.
