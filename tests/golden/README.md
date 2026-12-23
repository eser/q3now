# Golden files

Use the owning test to review and refresh a baseline. Some tests compare
pixels, others verify the exact file bytes. In particular the lighting
manifest pins the encoded PNG hashes.

| Files | Consumer |
| --- | --- |
| A_spawn through E_low PNGs | smoke-map-transition.sh and visual-render-features.sh |
| gtao, viewport, dlight_shadow, scene, chromatic and scene_tiles | visual-render-features.sh |
| lighting/lava-sanctum | lighting-reference-contract-test.mjs |
| sky | ral-sky-fixture-goldens-analyze.py |
| wiredui_corners and wiredui_screenshot_matrix | wiredui-corner-check.sh and wiredui-screenshot-matrix-check.sh |
| botnav traces | nav-trace-gate.sh |

## Historical captures

At revision e2810261b the phase* and 8_3_6_* groups contained 368 PNGs
(1,602,679,023 bytes, 247 distinct Git blobs). No current test or build
rule referenced these groups. The Phase 3e note documents the display
limits behind those captures. Keep the evidence separate from active
baseline refreshes. The five root TGA files also had no identified consumer.
Their decoded RGB pixels differ from the corresponding PNGs.

A read-only size experiment concatenated each historical PNG's IDAT payload,
inflated it, recompressed the same scanlines using zlib level 1 and verified
the inflated bytes again. With one IDAT chunk per file the projected total
was 34,492,695 bytes. This estimates checkout size. Git already shares
identical blobs and compresses objects. Replacing the images would change
their file hashes and retain the previous blobs in history.
