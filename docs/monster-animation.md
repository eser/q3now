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
