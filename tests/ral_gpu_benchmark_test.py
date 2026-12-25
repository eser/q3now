# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Host-only checks for the fixed-camera benchmark's timing and presentation accounting."""
import json
from pathlib import Path
import runpy
import tempfile
import unittest
import struct
import zlib

benchmark = runpy.run_path(str(Path(__file__).with_name("ral-gpu-benchmark.py")))
vulkan_blocks = benchmark["vulkan_blocks"]
vulkan_slot_wait = benchmark["vulkan_slot_wait"]


class PresentationTest(unittest.TestCase):
    def test_metal_nested_calls_require_complete_coverage(self):
        parse = benchmark["metal_nested_calls"]
        log = ("metal nested calls v1: frames=2 scene_commit_ns=4000 "
               "present_ns=2000 output_commit_ns=6000\n")
        self.assertEqual(parse(log, 4), {})
        self.assertEqual(parse("", 0), {})
        self.assertEqual(parse(log * 2, 4), {
            "scene_commit_ms": 0.002, "present_call_ms": 0.001,
            "output_commit_ms": 0.003,
        })

    def test_saved_webgpu_regression(self):
        def capture(root, intervals):
            meta = {}
            for scene in ("fx/webgpu", "static/webgpu"):
                path = root / scene
                path.mkdir(parents=True, exist_ok=True)
                meta[scene] = dict(samples=201, fps_limit=250, presentations=201, dropped_events=0)
                (path / "timestamps.json").write_text(json.dumps(dict(adapter={}, intervalsMs=intervals)))
            (root / "gpu.json").write_text(json.dumps(meta))

        compare = benchmark["compare_webgpu"]
        with tempfile.TemporaryDirectory() as tmp:
            a, b = Path(tmp) / "before", Path(tmp) / "after"
            capture(a, [10] * 200)
            capture(b, [10.05] * 200)
            self.assertFalse(compare(a, b))
            capture(b, [10.2] * 200)
            self.assertTrue(compare(a, b))
            capture(b, [10] * 197 + [11] * 3)
            self.assertTrue(compare(a, b))
            capture(b, [10] * 199)
            with self.assertRaises(ValueError):
                compare(a, b)

    def test_native_capture_rejects_black_frame(self):
        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

        header = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 1280, 720, 8, 2, 0, 0, 0))
        pixels = b"\x01" + bytes(1280 * 3)
        def check(payload):
            benchmark["check_native_capture"](header + chunk(b"IDAT", zlib.compress(payload)) + chunk(b"IEND", b""))

        with self.assertRaisesRegex(ValueError, "black"):
            check(pixels * 720)
        check((pixels[:-1] + b"\xff") * 720)

    def test_windowed_feedback(self):
        def event(ts, pid=1, name="SwapEndToPresentationCompositorFrame"):
            return dict(ts=ts, pid=pid, name=name)

        events = [event(0, name="wired-start"), event(50000, name="wired-end"),
                  event(-5000), event(0), event(10000), event(10000), event(20000),
                  event(30000, pid=2), event(40000), event(50000)]
        result = benchmark["webgpu_presentation"](events[::-1])
        self.assertEqual(result["presentations"], 4)
        self.assertEqual(result["presented_fps"], 80)
        self.assertAlmostEqual(result["mean_present_ms"], 40 / 3)
        self.assertAlmostEqual(result["p99_present_ms"], 19.8)
        self.assertEqual(result["long_intervals"], 1)
        self.assertEqual(result["max_present_ms"], 20)
        for incomplete in [events[1:], events[:2], events + [events[0]]]:
            with self.assertRaises(RuntimeError):
                benchmark["webgpu_presentation"](incomplete)


class VulkanTimingTest(unittest.TestCase):
    legacy = "gpu (200f avg, ms):  draw=1.0  present_prep=3.0  total=4.0\n"
    split = ("gpu (200f avg, ms): draw=1.0 scene_tail=0.5 submit_gap=2.4 "
             "present_prep=0.1 total=4.0\n")

    def test_separate_gap_and_keep_draw(self):
        rows, details = vulkan_blocks(self.split)
        self.assertEqual(rows, [(200, 1.6)])
        self.assertEqual(details[0]["span_ms"], 4.0)
        self.assertEqual(details[0]["present_prep_ms"], 0.1)

    def test_slot_wait_requires_complete_coverage(self):
        block = "vk perf v2: epoch=1 count=200 valid=200 acquire_total_us=1 main_slot_wait_total_us=600000\n"
        self.assertEqual(vulkan_slot_wait(block * 3, 600), 3.0)
        self.assertIsNone(vulkan_slot_wait(block, 600))
        self.assertIsNone(vulkan_slot_wait(block.replace("valid=200", "valid=199"), 200))
        self.assertIsNone(vulkan_slot_wait("", 0))

    def test_temporal_requires_full_lane_coverage(self):
        log = self.split.replace("draw=1.0", "temporal_resolve=1.0 temporal_store=0.1")
        log += self.split.replace("200f", "100f").replace("draw=1.0", "temporal_resolve=4.0")
        self.assertEqual(benchmark["vulkan_temporal"](log), {"temporal_resolve_ms": 2.0})
        self.assertEqual(benchmark["vulkan_temporal"](self.legacy), {})

    def test_frame_percentiles_require_contiguous_samples(self):
        log = ("frame samples v1: bucket=1 first=0 ns=1000000,2000000\n"
               "frame samples v1: bucket=1 first=2 ns=3000000\n"
               "frame samples v1: bucket=2 first=0 ns=4000000,5000000\n")
        pacing = benchmark["native_pacing"]
        self.assertEqual(pacing(log, 6), dict(p95_interval_ms=4.8, p99_interval_ms=4.96))
        self.assertEqual(pacing(log, 7), {})
        self.assertEqual(pacing(log.replace("first=2", "first=1"), 6), {})

    def test_pacing_excludes_warmup_and_retains_bucket_boundary(self):
        pacing = benchmark["vulkan_pacing"]
        first = ("vkPacing v1: frames=199 over4ms=3 dominant=acquire:0,slot_wait:2,"
                 "submit:1,present:0,other:0 max_us=...\n")
        log = first + first.replace("199", "200")
        result = pacing(log, 400)
        self.assertEqual(result["renderer_intervals"], 399)
        self.assertEqual(result["renderer_over4ms"], 6)
        self.assertEqual(result["renderer_over4ms_dominant"]["slot_wait"], 4)
        for bad in (first, log.replace("199", "704"), log.replace("submit:1", "submit:0")):
            with self.assertRaises(RuntimeError):
                pacing(bad, 400)
        self.assertEqual(pacing("", 400), {})

    def test_unpaired_feedback(self):
        log = ("limiter_ns=1 input_ns=1000 submit_ns=2000 present_request_ns=0 end_ns=3000 display_delay_us=5000\n"
               "limiter_ns=2 input_ns=0 submit_ns=3000 present_request_ns=3000 end_ns=4000\n")
        self.assertEqual(benchmark["native_frame_stages"](log), dict(timeline_frames=2,
            submit_samples=1, sample_to_submit_ms=0.001, present_request_samples=0,
            display_feedback_samples=1, request_to_display_ms=5.0))

    def test_single_submission_tail(self):
        log = self.legacy.replace("draw=1.0", "scene_tail=1.0")
        self.assertEqual(benchmark["vulkan_temporal"](log), dict(scene_tail_ms=1.0, present_prep_ms=3.0))
        self.assertEqual(vulkan_blocks(log), ([(200, 4.0)], []))

    def test_legacy_span(self):
        self.assertEqual(vulkan_blocks(self.legacy), ([(200, 4.0)], []))

    def test_mixed_layout_rejected(self):
        with self.assertRaises(RuntimeError):
            vulkan_blocks(self.legacy + self.split)


if __name__ == "__main__":
    unittest.main()
