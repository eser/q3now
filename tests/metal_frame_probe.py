# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Instrument a private copy of ral_metal_present.mm for a single focused leg."""
from pathlib import Path


def inject(source):
    def insert(marker, code):
        nonlocal source
        if source.count(marker) != 1:
            raise ValueError(f"expected one {marker}")
        source = source.replace(marker, code + "\n" + marker)

    insert("[present->drawable addPresentedHandler:", r"""
                auto *row = traceSubmit ? wired_probe_request(serial, requestNs) : nullptr;
                if (row) [command addCompletedHandler:^(id<MTLCommandBuffer> cb) {
                    row->start = (uint64_t)(cb.GPUStartTime * 1e9);
                    __atomic_store_n(&row->end, (uint64_t)(cb.GPUEndTime * 1e9), __ATOMIC_RELEASE);
                }];
    """)
    insert("if ( drawable.presentedTime > 0 )", """
                    if (row) __atomic_store_n(&row->shown,
                        1 + (uint64_t)(drawable.presentedTime * 1e9), __ATOMIC_RELEASE);
    """)
    insert("late->unavailable = qtrue;", """
        if (late->measure) wired_probe_request(0, clock_gettime_nsec_np(CLOCK_UPTIME_RAW));
    """)
    insert("if ( traceSubmit ) lateAcquire->handlerBegin", r"""
        static unsigned long width, height;
        if (width != present->drawable.texture.width || height != present->drawable.texture.height) {
            width = present->drawable.texture.width;
            height = present->drawable.texture.height;
            fprintf(stderr, "PROBESIZE %lux%lu\n", width, height);
        }
    """)
    insert("free( present );", "wired_probe_flush();")
    header = Path(__file__).resolve().with_suffix(".h")
    return f'#include "{header}"\n' + source


def reverse_shadow_order(source):
    """Replay the same independent slices in reverse submission order for counters."""
    marker = "for (unsigned i=0; i<WIRED_SHADOW_TILES; ++i) {"
    begin = source.index("if (p->shadowSamples) " + marker)
    end = source.index("bool model = wired_shadow_model_layer(i);", begin)
    loops = source[begin:end]
    if loops.count(marker) != 2:
        raise ValueError("unexpected shadow submission order")
    # Reverse both the first/last timing scan and encoder dispatch.
    return source[:begin] + loops.replace(marker, "for (unsigned i=WIRED_SHADOW_TILES; i-- > 0;) {") + source[end:]
