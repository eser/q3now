# Q1 episode validation (TASK-41)

## 2026-12-24 · Normal difficulty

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

## Progression blockers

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
directory containing your own `PAK0.PAK` and `PAK1.PAK`. The harness uses
temporary map copies and private server homes. It disables sound, runs
50 Hz simulation steps and skips wall-clock waits after navigation is ready.
The recorded run used the local working tree including pending bot navigation
changes. Navigation timing and the sampled positions can vary.

```sh
python3 tests/q1-episodes.py --mode play --jobs 3
python3 tests/q1-episodes.py --mode encounter e1m7 e3m5 e4m1 e4m2 e4m6
python3 tests/q1-episodes.py --mode contacts
python3 tests/q1-episodes.py --mode chain
```

Run each command independently. Append `--verify-only` to check the logs
in `build/campaign41/` again against the local BSP inventory. A verified
run returns 0 for complete checks, 1 for outstanding objectives or missing
progression entities, and 2 for log validation errors. The recorded run
returned incomplete results for all 30 play cases, eight contact cases
(three missing pickups and five hub exits with the missing gate), and
the chain. The five encounter probes passed.
