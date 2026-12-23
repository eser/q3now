# Monster animation in q3now

The server owns movement, attack events and collision. The client samples
poses from snapshots. Sampling the same snapshot several times must never
fire a weapon, emit sound or change the actor's bounds.

## Choosing a rig

A single body uses the character Lua `clips` bindings. For example, Soldier
maps the `shoot` chain to the IQM `shoot` clip with `attack` as the fallback.
The fire marker divides the source and destination ranges so clips of
different lengths can share an event time. MDL uses the source frame ranges.

For layered posing, declare a single `<character>_natural` part and export
an IQM with `LEGS_IDLE`, `LEGS_RUN` and `TORSO_STAND`. Use the same rigid,
unit-scale sockets and surface order as the segmented player rig. Each
surface is a mask authored through its skin weights.

| Surface | Joint group | Pose source |
| --- | --- | --- |
| 0 · l_legs | Pelvis and legs | Locomotion, including the moving tag_torso |
| 1 · u_torso | Spine and arms | Upper clip attached at tag_torso, including tag_head |
| 2 · h_head | Head | Upper clip with additional look rotation at tag_head |

A missing socket causes one whole-body draw. Continuous meshes with weights
crossing those boundaries need a different rig or a per-joint mixer.

## Layer priority

1. Death takes the whole rig and clears the server layer state. The built-in
   fallback is `BOTH_DEATH1`.
2. A leap takes the whole rig through landing. Its fallback is `LEGS_JUMP`.
3. Stalking and waiting in ambush select `LEGS_WALKCR` and `LEGS_IDLECR`
   when available. The last valid sight observation drives bounded aim.
   The torso takes 40% of the turn and the head takes the rest.
4. Shotgun fire starts visual recovery. After 200 ms, `TORSO_RELOAD` plays
   once, or `TORSO_DROP` and `TORSO_RAISE` play in sequence. This does not
   extend the server cooldown. Damage adds pitch and roll for 240 ms.

## Verification

Build `monster_clip_test` and run `ctest --test-dir build -R monster_clips`.
Run `python3 tests/q1-campaign-doors.py` with local campaign data for the
server events. For a visual check, use a private segmented test rig such
as Bastion. At 450 ms after fire, sample a crouched walk with 55 degrees
of yaw to the target. Compare it with the same pose 40 ms after a hit.
Keep the leg and reload frames fixed. Verify that the upper body recoils,
the waist stays connected and the head keeps its look offset. Interrupt
with a leap, then death. Each should submit a single whole-body pose.
Keep model copies and captures outside the shipping packages.

## Optional foot IK

Use the segmented contract above with an `ik_root` joint at horizontal
origin in the rest pose. This name opts the model into nine surfaces.
Surface 0 now holds the pelvis. Keep the upper body and head at 1 and 2.
The extra surfaces must rotate independently. Use rigid weights and
overlapping geometry around the knee and ankle to avoid gaps.

| Surface | Geometry | Joint at pivot |
| --- | --- | --- |
| 3, 6 | Left, right thigh | `ik_hip_l`, `ik_hip_r` |
| 4, 7 | Left, right shin | `ik_knee_l`, `ik_knee_r` |
| 5, 8 | Left, right boot | `ik_ankle_l`, `ik_ankle_r` |

Put `ik_sole_l` and `ik_sole_r` directly under each ankle at the contact
plane. Local +Y points left. The toe and heel probes assume the boot
extends forward 1.65 times the ankle height and backward 0.75 times it.
The test gait alternates support every 12 horizontal game units. These
proportions target a humanoid the size of Bastion. Other proportions may
need different probe distances and stride lengths.

The client removes the horizontal offset of `ik_root` from the draw origin.
The server trajectory owns travel, including charge and leap. The client
reads the hull depth from the snapshot and checks for a walkable plane
within the server's 18-unit step range. During stance it holds XY on the
static world and checks elevation again. On movers it samples the surface
each frame. There is no persistent mover-relative lock. The solver lowers
the visual pelvis for reach and solves both knees before attaching the
upper body. Unsupported legs retain the source pose. The solver releases
anchors on a leap, death, teleport or discontinuity in playback.

Marked skeletal attacks start each tick at the corresponding event pose.
The forward lean grows during preparation and recedes after contact.
An obstacle trace limits this cosmetic motion. Damage and attack range
still come from the server.

### Measuring contact

Run `build/monster_clip_test` for the synthetic rig. The test checks the
submitted surface transforms, knee and ankle continuity, stance slip,
sole height, wall clipping, missing ground and attack timing. For a visual
replay, record the same pose from the side (XZ) and front (YZ). Measure
displacement between consecutive stance samples in world units before
projection to pixels. Check the lowest boot vertices against the floor
separately. An ankle marker alone can miss a toe crossing a stair edge.
