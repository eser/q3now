# Q1 episode validation (TASK-41)

## Rune progression (TASK-43, 2026-12-24)

The campaign uses the four low bits of `g_q1ServerFlags`. A live player
touching an `item_sigil` sets the bits from its spawnflags before the
pickup fires its targets. Revisiting a rune map still fires the local
targets even if the bit was already set. The archived server cvar carries
progress between maps. Campaign snapshots (CPG2) carry the four bits as
well, so loading a slot restores its own progress. CPG1 predates rune
tracking and defaults to zero. The separate .psw format is unchanged.

With all episodes installed, New Game clears the bits and opens START.
Shareware starts on E1M1. On START a collected rune adds a solid wall over
that episode entrance. Any rune selects `info_player_start2`. The boss
gate is solid until all four bits are present. The three registered-only
doors use the mounted retail maps. See the base QuakeC sources at
`634eefa` in `items.qc` (sigil_touch), `misc.qc` (func_episodegate,
func_bossgate) and `client.qc` (SelectSpawnPoint).

| Pickup | Model | Cumulative bits in test order | Effect |
| --- | --- | ---: | --- |
| E1M7 | end1.mdl | 1 | Wake Chthon via t4 |
| E2M6 | end2.mdl | 3 | Open `*75` via t87 |
| E3M6 | end3.mdl | 7 | Open `*60` and `*61` via t168 |
| E4M7 | end4.mdl | 15 | Open the final route on return to START |

The packaged headless tests passed 39 independent links and the 35-hop
route with real rune touches. The E3M6 exit now admits the player hull
after the doors move. All 16 bit combinations passed the solid brush,
spawn point, campaign save/restore and registered-door probes. Arena6
recorded ten combat kills in the four-bot regression. On Release Metal
with packaged WASM, placing the player on E2M6's rune changed the flags
from 0 to 2. Loading START kept 2 and placed the player at the second
entrance (view position 544 1536 54). A second Release Metal run loaded
E1M7, E2M6, E3M6 and E4M7 in order and used `setviewpos` at each rune.
The WASM server reported 1, 3, 7, 15 and then 15 on START. The menu
regression also restored a campaign on its first frame after a cold launch.
These controlled tests leave
TASK-41's independent playthrough criterion open.

### Local data and Release rendering

Rebuild the launcher and use
`q3now-launcher assets import-q1 /path/to/id1/PAK1.PAK` with your own
installation. The private `base/pax05.sw3z` contains the E2–E4 and END
maps, three rune models and the existing retail character assets (73
entries). PAK0 supplies START, E1, end1.mdl and the pickup sound. Keep
the archives and derived content out of distributions and Git.

The importer does not generate renderer catalogs. For Release Metal,
load each new map with a Debug Metal renderer on the same packages and
run `projectCookMaterials`. Keep the resulting `base/materials/cooked`
products alongside the existing ones in that profile. A catalog generated
from a loose BSP or a different archive may not match. A rejected catalog
can lead to a renderer failure on the following map load.

## Earlier TASK-41 baseline · Normal difficulty

The campaign remains incomplete. Visor reached E1M2 from E1M1 after about
35 seconds. The other 29 independent starts reached the 120-second simulation
limit. The exit order produced 99 bot kills across 25 maps and no secrets.
It does not ask the bot to hunt for secrets. A timeout alone cannot distinguish
navigation limits, combat, puzzles and map bugs.

| Episode | Maps | Live monsters with Lua AI | Visor kills | Secrets awarded in isolation | Natural exits |
| --- | ---: | ---: | ---: | ---: | ---: |
| E1 | 8 | 248 | 37 | 26 | 1 |
| E2 | 7 | 339 | 25 | 24 | 0 |
| E3 | 7 | 299 | 15 | 24 | 0 |
| E4 | 8 | 468 | 22 | 38 | 0 |
| Total | 30 | 1354 | 99 | 112 | 1 |

## Controlled checks

The server matched the Normal BSP inventory on every episode map.
Each live monster had behavior state, a think callback and a successful
Lua decision. This checks initialization. It cannot establish that every
individual fight is playable.

All 112 secrets incremented the counter exactly once across two activations.
Of 109 direct volumes, 105 had a clear player hull in the sampling grid.
E1M1 `*44`, E1M3 `*103`, E3M1 `*57` and E4M7 `*61` needed contact
inside obstructed geometry at map start. The remaining three used target
events from the two counter inputs on E1M4 and the buttons on E2M7 and E3M6.
These checks bypass the approach and any prerequisite puzzles.

All 34 outgoing episode links and five START links loaded their intended
destinations with the expected monster counts. One server also followed
35 transitions from START through the four episodes, returning to START
between episodes and finally loading END. The detours were E1M4 → E1M8 → E1M5,
E2M3 → E2M7 → E2M4, E3M4 → E3M7 → E3M5 and E4M5 → E4M8 → E4M6.
The probe placed a test client at each exit and used the game's changelevel
handler. It did not carry a live player through the route or fight the final boss.

## Baseline blockers before TASK-43

- Only E1M7 retains its pickup. `SP_q1_item_sigil` in
  `entities/g_q1_chthon.inc` discards bits 2, 4 and 8. E2M6 loses the
  `t87` input for door `*75`. E3M6 loses `t168` for doors `*60` and
  `*61` and its exit `*59` required an obstructed contact. E4M7 has no
  pickup target but cannot record its rune either.
- START had no linked boss gate even on a fresh server. Both gate spawn
  functions in `entities/g_mover_q1.c` free their entities. Reaching END
  does not prove four-rune progression. TASK-43 covers pickup, persistence
  and gate behavior.
- Recast skipped the water-edge pass after exhausting its trace budget in
  E1M3, E3M5 and E4M8. The logs do not establish that this caused the timeouts.

## Independent starts

Battle counts distinct monster entity numbers entering the battle state.
A monster may die before that transition. Kills count only kills credited
to Visor. Coordinates are the last one-second sample, useful for replay.

| Map | Battle | Kills | Secrets available | Last position | Destination |
| --- | ---: | ---: | ---: | --- | --- |
| e1m1 | 20 | 15 | 6 | 1325 698 -255 | e1m2 |
| e1m2 | 5 | 4 | 3 | 1192 1152 80 | timeout |
| e1m3 | 8 | 5 | 3 | 67 -1103 -23 | timeout |
| e1m4 | 4 | 2 | 3 | 4 1612 904 | timeout |
| e1m5 | 21 | 9 | 5 | -1423 1902 24 | timeout |
| e1m6 | 3 | 1 | 4 | 375 655 24 | timeout |
| e1m7 | 0 | 0 | 0 | -112 399 56 | timeout |
| e1m8 | 2 | 1 | 2 | 723 415 -711 | timeout |
| e2m1 | 6 | 6 | 7 | 1835 816 -23 | timeout |
| e2m2 | 3 | 3 | 3 | 153 -1143 88 | timeout |
| e2m3 | 1 | 1 | 4 | 191 -480 -39 | timeout |
| e2m4 | 1 | 1 | 4 | 783 568 56 | timeout |
| e2m5 | 8 | 6 | 2 | -848 -1108 -199 | timeout |
| e2m6 | 1 | 1 | 2 | 400 127 -487 | timeout |
| e2m7 | 9 | 7 | 2 | 40 191 -26 | timeout |
| e3m1 | 4 | 3 | 5 | -310 373 -135 | timeout |
| e3m2 | 4 | 2 | 3 | 379 750 24 | timeout |
| e3m3 | 0 | 1 | 2 | 759 -207 24 | timeout |
| e3m4 | 4 | 2 | 4 | 760 -147 -103 | timeout |
| e3m5 | 0 | 0 | 4 | 728 -2455 -1231 | timeout |
| e3m6 | 10 | 6 | 2 | 367 -495 24 | timeout |
| e3m7 | 6 | 1 | 4 | -856 -83 -503 | timeout |
| e4m1 | 0 | 0 | 4 | 1472 495 672 | timeout |
| e4m2 | 0 | 0 | 5 | -151 271 1192 | timeout |
| e4m3 | 1 | 1 | 3 | 311 207 24 | timeout |
| e4m4 | 10 | 9 | 5 | 704 -1152 24 | timeout |
| e4m5 | 6 | 4 | 4 | 1348 -1103 91 | timeout |
| e4m6 | 0 | 0 | 4 | -248 -1735 200 | timeout |
| e4m7 | 7 | 5 | 9 | -31 -1079 24 | timeout |
| e4m8 | 10 | 3 | 4 | 384 281 -92 | timeout |

A separate 15-second probe placed Visor in clear view of one live monster
on each map without a bot kill. All five targets entered battle (E1M7,
E3M5, E4M1, E4M2, E4M6). Visor killed the selected target on E3M5.
These encounters are excluded from the independent totals.

## Reproduction

Use Python 3.10+ and a current macOS arm64 Ninja build in `build/` with
the headless server, native gamesv module, system and q3now packages.
Set `WIRED_CONTENT_ROOT` to the local launcher profile containing
`base/pax01.sw3z` and `base/pax05.sw3z`. Set `WIRED_Q1_ID1` to the
directory containing your own `PAK0.PAK` and `PAK1.PAK`. The harness reads the PAKs for expected counts and plays from the
mounted packages in private server homes. Use the updated import above.
`WIRED_Q1_RETAIL` can point at an alternate local pax05.sw3z. It disables sound, runs
50 Hz simulation steps and skips wall-clock waits after navigation is ready.
The recorded run used the local working tree including pending bot navigation
changes. Navigation timing and the sampled positions can vary.

```sh
python3 tests/q1-episodes.py --mode play --jobs 3
python3 tests/q1-episodes.py --mode encounter e1m7 e3m5 e4m1 e4m2 e4m6
python3 tests/q1-episodes.py --mode contacts
python3 tests/q1-episodes.py --mode chain
python3 tests/q1-episodes.py --mode hub
```

Run each command independently. Append `--verify-only` to check the logs
in `build/campaign41/` again against the local BSP inventory. A verified
run returns 0 for complete checks, 1 for outstanding objectives or missing
progression entities, and 2 for log validation errors. Contacts, chain and hub should now
return 0. The earlier independent play baseline returned 1 and the
five controlled encounter probes passed.
