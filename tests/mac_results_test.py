# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import struct
import tempfile
import unittest
from pathlib import Path

from mac_benchmark import actions, matrix
from mac_results import report


class MacLatency(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.path = Path(d.name) / "00-metal-1111-250"
        self.path.mkdir()
        (self.path / "client.log").write_text(
            "pixels=2560x1440\n212 2360 82 -45 0\nTASK280 flags=1111 cap=250 HUD=1 gun=1"
        )
        (self.path / "events.txt").write_text(
            "1000000000 0 3\n3000000 13000000 1\n7000000 17000000 100\n9000000 19000000 101\n"
        )
        self.rows = []
        for i in range(4):
            raw = 1000000000 + i * 4000000
            ticks = raw - 990000000
            self.rows.append(
                [
                    i + 1,
                    raw,
                    ticks,
                    raw,
                    13000000 if i == 1 else 0,
                    17000000 if i == 2 else 0,
                    2,
                    3,
                    4,
                    1,
                    1 + i * 4000000,
                    2,
                    1,
                    int(i == 2),
                    2,
                    int(i > 0),
                ]
            )
        self.rows[-1][1] = 2000000001
        self.display = [
            [1, 91, 1000000000, 1001000000],
            [2, 92, 1004000000, 1008000000],
            [3, 93, 1008000000, 1010000000],
        ]

    def check_rows(self):
        for name, fmt, rows in [
            ("frames", "<16Q", self.rows),
            ("shown", "<4Q", self.display),
        ]:
            if name == "shown":
                rows = reversed(rows)
            (self.path / (name + ".bin")).write_bytes(
                b"".join(struct.pack(fmt, *row) for row in rows)
            )
        return report(self.path, 1)

    def test_occluded_replay_is_ineligible(self):
        trace = self.path / "occluded.bin"
        trace.write_bytes(bytes([0, 1, 0, 1]))
        result = self.check_rows()
        self.assertEqual(result["occluded_frames"], 1)
        self.assertFalse(result["eligible"])
        trace.write_bytes(bytes([0]))
        with self.assertRaisesRegex(ValueError, "Mismatched occlusion"):
            self.check_rows()

    def test_missing_callback_is_not_zero(self):
        self.display[0][3] = 0
        self.display.pop()
        (self.path / "gpu-end.bin").write_bytes(struct.pack("<2Q", 1, 1000900000))
        result = self.check_rows()
        self.assertEqual(result["metal_callbacks"], dict(total=2, zero=1,
                         zero_gpu_complete=1, longest_zero_run=1, valid=1))
        self.assertEqual(result["receipts"]["missing"], 1)

    def test_admission_evidence(self):
        trace = self.path / "admission.bin"
        rows = [(1, 6000, 0), (2, 0, 125), (3, 0, 0), (4, 8100, 500)]
        trace.write_bytes(b"".join(struct.pack("<3Q", *row) for row in rows))
        evidence = self.check_rows()["admission"]
        self.assertEqual(evidence["receipts"], 1)
        self.assertEqual(evidence["adjustment_ms"]["n"], 1)
        self.assertEqual(evidence["adjustment_ms"]["mean"], .125)
        trace.write_bytes(trace.read_bytes()[24:])
        with self.assertRaisesRegex(ValueError, "Mismatched admission"):
            self.check_rows()

    def test_unique_receipt_export(self):
        self.check_rows()
        lines = (self.path / "input-display.csv").read_text().splitlines()
        self.assertEqual(len(lines), 3)
        self.assertEqual(lines[1], "2,move,13000000,1003000000,92,1004000000,1008000000,5000000")
        self.display.append(self.display[1])
        with self.assertRaisesRegex(ValueError, "Duplicate display"):
            self.check_rows()

    def test_reject_failed_replay(self):
        with (self.path / "client.log").open("a") as f:
            f.write("\ncooked material catalog rejected")
        with self.assertRaisesRegex(ValueError, "Renderer failed"):
            self.check_rows()

    def test_cold_press_keeps_command_cost_without_display(self):
        self.rows[2][6:9] = [2, 123000002, 123000003]
        self.display.pop()
        result = self.check_rows()
        self.assertEqual(result["first_press_cmd_to_submit_ms"], 123)
        self.assertEqual(result["first_press_interval_ms"], 4)
        self.assertEqual(result["first_press"]["lost"], {"no_display": 1})

    def test_windowed_requires_matching_window_state(self):
        with (self.path / "client.log").open("a") as log:
            log.write("\nTASK280 activation=prohibited\nTASK280 profile=windowed\n")
        with self.assertRaisesRegex(ValueError, "focus"):
            self.check_rows()
        for row in self.rows:
            row[9] = 3
        result = self.check_rows()
        self.assertEqual(result["profile"], "windowed")
        self.assertEqual(result["press"]["n"], 1)
        self.assertEqual(result["move"]["n"], 1)
        self.rows[0][9] = 2
        with self.assertRaisesRegex(ValueError, "focus"):
            self.check_rows()

    def test_fullscreen_requires_focus_and_settled_pixel_extent(self):
        with (self.path / "client.log").open("a") as log:
            log.write("\nclient-ui-resolution generation=4 logical=1800x1130 ui=3600x2260 dpi=2.000"
                      "\nTASK280 profile=fullscreen pixels=3600x2260\n")
        with self.assertRaisesRegex(ValueError, "focus"):
            self.check_rows()
        for row in self.rows:
            row[9] = 4
        result = self.check_rows()
        self.assertEqual(result["profile"], "fullscreen")
        self.assertEqual(result["frames_per_second"], [3])
        with (self.path / "client.log").open("a") as log:
            log.write("client-ui-resolution generation=5 logical=1800x1169 ui=3600x2338 dpi=2.000\n")
        with self.assertRaisesRegex(ValueError, "drawable"):
            self.check_rows()

    def test_gpu_end_join_uses_frame_not_record_order(self):
        (self.path / "gpu-end.bin").write_bytes(b"".join(
            struct.pack("<2Q", *row) for row in [
                (3, 1011000000),  # after reported presentation
                (2, 1006000000),
                (1, 999500000),   # work finished before the request
                (99, 1000000000), # unrelated callback
            ]))
        result = self.check_rows()
        self.assertEqual(result["receipts"]["inconsistent_gpu_time"], 1)
        self.assertEqual(result["stages"]["request_to_gpu_end"]["mean"], .75)
        self.assertEqual(result["stages"]["gpu_end_to_display"]["mean"], 1.75)

        split = result["move"]["pipeline_ms"]
        self.assertEqual(split["mean"], dict(n=1, total=5, event_to_request=1,
                                             request_to_gpu_end=2, gpu_end_to_display=2))
        self.assertEqual(split["mean"], split["slowest_percent"])
        self.assertNotIn("pipeline_ms", result["press"])

    def test_metal_display_tail_requires_exact_successor(self):
        from mac_results import metal_display_tail

        completed = {i: i * 10**7 for i in (1, 3, 5, 7)}
        shown = {i: (i, end - 1, end + i * 10**6) for i, end in completed.items()}
        ends = {**completed, 2: 11000000, 4: 34000000, 8: 69000000}
        tail = metal_display_tail(shown, completed, ends)
        self.assertEqual(tail["next_done"]["mean"], 1)
        self.assertEqual(tail["next_pending"]["mean"], 3)
        self.assertEqual(tail["unknown"]["n"], 2)
        self.assertEqual(tail["unknown"]["mean"], 6)

    def test_metal_completion_needs_immediate_predecessor(self):
        from mac_results import metal_completion_windows
        shown = {2: (1, 1000000, 4000000), 3: (2, 4000000, 7000000)}
        ends = {1: 2000000, 2: 3000000, 3: 6000000}
        q = metal_completion_windows(shown, {2: ends[2], 3: ends[3]}, ends)
        self.assertEqual(q["previous_outstanding"]["mean"], .5)
        self.assertEqual(q["after_previous"]["mean"], 1.5)
        self.assertFalse(metal_completion_windows(shown, {3: ends[3]}, {1: ends[1]}))

    def test_metal_queue_clips_overlapping_and_disjoint_buffers(self):
        from mac_results import metal_queue
        trace = self.path / "metal-commands.bin"
        rows = [
            (2, 7, 8, 15, 11, 13, 17),
            (1, 1, 2, 9, 4, 9, 12),
            (3, 16, 18, 20, 19, 21, 23),
        ]
        trace.write_bytes(b"".join(struct.pack("<7Q", f, *(x * 10**6 for x in times))
                                    for f, *times in rows))
        shown = {2: (1, 10000000, 18000000), 3: (2, 17000000, 24000000)}
        q = metal_queue(trace, shown, {2: 17000000, 3: 23000000}, measured={1, 2, 3},
                        window=(3000000, 22000000))
        self.assertEqual(q["command_coverage"]["mean"], 17)
        self.assertEqual(q["prior_frames"]["mean"], 0.6667)
        self.assertEqual(metal_queue(trace, {}, {}, measured={2})["prior_frames"]["max"], 1)
        self.assertEqual(q["frame_work"]["n"], 3)
        self.assertEqual(q["frame_work"]["mean"], round((10 + 9 + 4) / 3, 4))
        self.assertEqual(q["request_to_end"]["mean"], 6.5)
        self.assertEqual(q["outside_commands"]["mean"], 1)
        self.assertEqual(q["overlapping_previous"]["mean"], 1)
        self.assertEqual(q["current_without_previous"]["mean"], 4.5)
        self.assertEqual(q["scene_output_overlap"]["mean"], 1)
        self.assertEqual(q["request_to_first_start"]["mean"], .5)
        self.assertEqual(q["gap_between_commands"]["mean"], .5)
        self.assertNotIn("isolated_request_to_end", q)
        trace.write_bytes(trace.read_bytes() + struct.pack(
            "<7Q", 4, *(x * 10**6 for x in (24, 26, 29, 26, 27, 31))))
        isolated = []
        solo = metal_queue(trace, {4: (3, 25000000, 32000000)}, {4: 31000000}, isolated)
        self.assertEqual(isolated, [(24000000, 31000000, 5)])
        self.assertEqual(solo["isolated_request_to_end"]["mean"], 6)
        self.assertEqual(solo["isolated_command_span"]["mean"], 5)
        self.assertFalse(metal_queue(trace, shown, {2: 18000000, 1: 12000000}))

    def test_gpu_clock_uses_whole_commands_and_complete_intervals(self):
        from mac_gpu_clock import intervals

        second = 10**9
        rows = [dict(ns=i * second, mhz=500 + i) for i in range(5)]
        isolated = [(second * 2, second * 2 + 1, 3.9),
                    (second - 1, second + 1, 1),
                    (second, second + 1, 4),
                    (second * 2 - 1, second * 2 + 1, 8)]
        self.assertEqual(list(intervals(rows, second, second * 3, isolated)),
                         [(rows[2], [4]), (rows[3], [3.9])])
        self.assertEqual(list(intervals([rows[0], rows[2], rows[3]], 0, second * 3, isolated)),
                         [(rows[3], [3.9])])
        with self.assertRaisesRegex(ValueError, "Non-monotonic"):
            list(intervals(rows + rows, 0, second * 4, isolated))

    def test_metal_frequency_comparison(self):
        from mac_gpu_clock import matched

        def sample(mhz, thermal=0, off=10):
            return dict(mhz=mhz, thermal=thermal, off=off), [4.2]

        control = [sample(1000), sample(1001)]
        candidate = [sample(1000, thermal=1), sample(1000, off=16), sample(1012),
                     sample(1002), (sample(1000)[0], [])]
        self.assertEqual(list(matched(control, candidate)), [(control[1], candidate[3])])

    def test_controller_groups_keep_unavailable_samples_out(self):
        from mac_gpu_clock import controller_groups

        row = dict(fast_die="0", slow_cltm="0", discrete="0", ppm_full="100")
        samples = [(row, [4]), ({}, [3]), (dict(row, fast_die="83"), [5]),
                   (dict(row, slow_cltm="90"), [7]), (dict(row, discrete="40"), [6])]
        groups = controller_groups(samples)
        self.assertEqual(list(groups), ["none", "fast_die", "slow_cltm", "mixed"])
        with self.assertRaises(ValueError):
            controller_groups([(dict(row, fast_die="101"), [5])])

    def test_metal_bloom_groups_require_four_verified_paths(self):
        from mac_gpu_clock import quartets

        frames = {i: i * 0.5 for i in range(4, 16)}
        modes = {i: int(i % 4 in (1, 2)) for i in frames}
        del frames[9]
        modes[14] = 0
        self.assertEqual(list(quartets(frames, modes)), [((2, 3.5), (2.5, 3))])

    def test_presentation_floor_without_gpu_trace(self):
        self.display[1][3] = 1011000000
        result = self.check_rows()
        self.assertEqual(result["move"]["request_to_display"]["over"], 1)
        self.assertEqual(result["move"]["request_to_display"]["mean"], 7)
        self.assertEqual(result["press"]["request_to_display"]["over"], 0)
        self.assertNotIn("pipeline_ms", result["move"])

    def test_negative_gpu_offset_stays_in_the_matched_total(self):
        (self.path / "gpu-end.bin").write_bytes(struct.pack("<2Q", 2, 1003500000))
        split = self.check_rows()["move"]["pipeline_ms"]["mean"]
        self.assertEqual(split, dict(n=1, total=5, event_to_request=1,
                                     request_to_gpu_end=-.5, gpu_end_to_display=4.5))

    def test_runtime_limits(self):
        from argparse import Namespace
        from mac_benchmark import runtime_failures, trials
        args = Namespace(profile="windowed", phase="runtime", compare=None, api="vulkan")
        self.assertEqual(trials(args), [("vulkan", 4, 15, 250, 0)])
        args.profile = "fullscreen"
        args.seconds = 30
        self.assertEqual(trials(args), [("vulkan", 4, 30, 250, 0)])
        args.phase = "screen"
        with self.assertRaisesRegex(ValueError, "requires runtime"):
            trials(args)
        args.phase = "passes"
        with self.assertRaisesRegex(ValueError, "Metal passes"):
            trials(args)
        args.api, args.seconds = "metal", 15
        self.assertEqual(trials(args), [("metal", 4, 15, 250, 0)])
        args.phase, args.profile, args.seconds = "runtime", "foreground", 8
        self.assertEqual(trials(args), [("metal", 4, 8, 250, 0)])
        stats = dict(n=95, scheduled=100, mean=4, p99=5.999)
        result = dict(profile="windowed", fps=250, displayed=120, move=stats, press=stats)
        self.assertFalse(runtime_failures(result))
        self.assertFalse(runtime_failures(dict(result, profile="fullscreen")))
        self.assertFalse(runtime_failures(dict(result, profile="foreground")))
        for change in (dict(occluded_frames=1), dict(fps=249), dict(displayed=0), dict(profile="background"),
                       dict(move=dict(stats, n=94)), dict(press=dict(stats, p99=6)),
                       dict(move=dict(stats, mean=6))):
            self.assertTrue(runtime_failures(dict(result, **change)))

    def test_limiter_waits(self):
        trace = self.path / "limiter.bin"
        trace.write_bytes(b"".join(
            struct.pack("<8Q", row[0], 1000000, 150000, 1800000, 600000,
                        100000, 1820000, 1830000) for row in self.rows))
        waits = self.check_rows()["limiter_ms"]
        self.assertEqual(waits["wall"]["mean"], 0.83)
        self.assertEqual(waits["deadline_overrun"]["mean"], 0.02)
        self.assertEqual(waits["admission"]["mean"], 0.01)
        trace.write_bytes(trace.read_bytes()[:-64])
        with self.assertRaisesRegex(ValueError, "Missing limiter evidence"):
            self.check_rows()

    def test_single_command_requires_explicit_mode(self):
        from mac_results import metal_queue
        trace = self.path / "metal-commands.bin"
        trace.write_bytes(struct.pack("<7Q", 1, 0, 0, 0, 1000000, 1250000, 3250000))
        self.assertFalse(metal_queue(trace, {}, {}, measured={1}))
        q = metal_queue(trace, {}, {}, measured={1}, single=True)
        self.assertEqual(q["frame_work"]["mean"], 2)
        self.assertEqual(q["first_queue"]["mean"], 0.25)
        self.assertEqual(q["prior_frames"]["max"], 0)

    def test_hitch_stack_uses_raw_replay_bracket(self):
        from mac_results import hitch_stacks

        trace = self.path / "hitch-stacks.tsv"
        trace.write_text(
            "98\t101\t3\t4\tstraddles\n"
            "115\t120\t3\t4\twait\tcaller\n"
            "123\t130\t3\t4\twait\tcaller\n"
            "201\t202\t1\t5\tmissing-frame\n"
        )
        hits = [dict(frame=2), dict(frame=4)]
        hitch_stacks(trace, [(1, 100), (2, 200), (4, 300)], hits)
        self.assertEqual(hits[0]["stacks_before_replay_stamp"],
                         [dict(state=3, samples=2, stack=("wait", "caller"))])
        self.assertEqual(hits[1]["stacks_before_replay_stamp"], [])

    def test_runnable_samples_exclude_waits_gaps_and_cpu_progress(self):
        from mac_results import hitch_stacks

        trace = self.path / "hitch-stacks.tsv"
        samples = [(1, 1, 10), (2, 1, 10), (3, 1, 20), (4, 3, 20),
                   (5, 1, 20), (10, 1, 20), (11, 1, 20)]
        trace.write_text("".join(
            f"{t*1000000}\t{t*1000000+1}\t{state}\t{cpu}\tpri=31/31\tpc\n"
            for t, state, cpu in samples
        ))
        hits = [dict(frame=2)]
        hitch_stacks(trace, [(1, 0), (2, 12000000)], hits)
        self.assertEqual(hits[0]["current_base_priority_samples"], {"31/31": 7})
        self.assertEqual(hits[0]["stacks_before_replay_stamp"][0]["stack"], ("pc",))
        self.assertEqual(hits[0]["sampled_runnable_without_cpu_ms"], 2)

    def test_worst_frame_uses_starting_id_and_separate_clocks(self):
        from mac_results import worst_client_frame
        from mac_impact_probe import METAL_PHASES

        rows = [r.copy() for r in self.rows]
        for row, begin in zip(rows, (10, 14, 101, 105)):
            row[10] = begin * 1000000
            row[11] = row[10] + 7000000
            row[6] = row[11]
            row[7] = row[6] + 79000000
        stages = [(row[0], 0, 0, row[7]-20000, row[7]-12000, 0, 3000000) for row in rows]
        def worst():
            return worst_client_frame(self.path, rows, stages, 0, 2000000000)

        result = worst()
        self.assertEqual(result["frame"], 2)
        self.assertEqual(result["interval"], 87)
        self.assertEqual(result["off_cpu"], 76)
        self.assertEqual(result["acquire"], 0.008)
        self.assertNotIn("metal_host", result)
        trace = self.path / "impact-phases.bin"
        with trace.open("wb") as f:
            f.seek(2 * 16 * len(METAL_PHASES))
            f.write(struct.pack("<4Q", 9000000000, 10, 9003000000, 1000010))
            f.write(bytes(16 * (len(METAL_PHASES) - 2)))
        self.assertEqual(worst()["metal_host"], {
            "world_prepare": {"wall": 3, "thread_cpu": 1, "off_cpu": 2}
        })
        from mac_results import client_hitches
        hits = client_hitches(self.path, rows, stages, 0, 2000000000)
        self.assertEqual([hit["frame"] for hit in hits], [2])
        self.assertEqual(hits[0]["unattributed_off_cpu"], 74)
        self.assertNotIn("pre_world_off_cpu_min", hits[0])
        with trace.open("r+b") as f:
            f.seek(2 * 16 * len(METAL_PHASES))
            f.write(struct.pack("<4Q", rows[1][1] - 3000000, 10, rows[1][1], 1000010))
        self.assertEqual(worst()["pre_world_off_cpu_min"], 73)
        self.assertEqual(client_hitches(self.path, rows, stages, 0, rows[2][1]), [])
        rows[2][0] += 1
        self.assertEqual(client_hitches(self.path, rows, stages, 0, 2000000000), [])
        rows[2][0] -= 1
        trace.write_bytes(b"")
        with self.assertRaisesRegex(ValueError, "Incomplete Metal phase"):
            worst()

    def test_hidden_is_not_display_evidence(self):
        with (self.path / "client.log").open("a") as log:
            log.write("\nTASK280 activation=prohibited\nTASK280 profile=background\n")
        for row in self.rows:
            row[9] = 2
        (self.path / "stages.bin").write_bytes(b"".join(
            struct.pack("<7Q", row[0], 0, 0, 10, 20, 0, 1100000)
            for row in self.rows
        ))
        result = self.check_rows()
        self.assertEqual(result["profile"], "background")
        self.assertEqual(result["stages"]["thread_cpu"]["mean"], 1.1)
        self.assertEqual(result["replay_schedule_slip_ms"]["n"], 3)
        self.assertEqual(result["replay_schedule_slip_ms"]["max"], 0)
        self.assertFalse(result["eligible"])
        for field in ("move", "press", "displayed", "receipts"):
            self.assertNotIn(field, result)
        with (self.path / "client.log").open("a") as log:
            log.write("TASK280 output=unpresented\n")
        with self.assertRaisesRegex(ValueError, "Unexpected display callbacks"):
            self.check_rows()
        self.display = []
        (self.path / "metal-commands.bin").write_bytes(b"".join(
            struct.pack("<7Q", row[0], *(row[1] + t * 100000 for t in (0, 1, 8, 7, 8, 11)))
            for row in self.rows
        ))
        result = self.check_rows()
        self.assertEqual(result["output"], "unpresented")
        self.assertEqual(result["metal_prior_frames_at_commit"]["n"], 3)
        self.assertNotIn("prior_frames", result["metal_queue_ms"])
        self.assertEqual(result["metal_queue_ms"]["frame_work"]["mean"], 1.0)
        self.assertEqual(result["metal_command_coverage_ms_per_second"], 3.0)
        self.assertFalse(result["eligible"])
        self.assertNotIn("displayed", result)
        self.assertNotIn("move", result)
        from mac_frequency import windows
        self.path.with_suffix(".power").write_text("AC Power")
        self.path.with_suffix(".csv").write_text(
            "ns,mhz,temp,thermal,cpu\n1000000000,900,66,0,5\n2000000000,920,65,0,6\n"
        )
        window, = windows(self.path, 1)
        self.assertEqual(window["cpu_ms"], [1.1, 1.1])
        self.rows[2][13] = 0
        with self.assertRaisesRegex(ValueError, "Incomplete hidden"):
            self.check_rows()
        self.rows[1][9] = 1
        with self.assertRaisesRegex(ValueError, "focus loss"):
            self.check_rows()

    def test_screen_policy(self):
        from argparse import Namespace
        from mac_benchmark import gains, trials

        args = Namespace(profile="background", phase="screen", compare=None, api="metal")
        self.assertEqual(list(trials(args)), [("metal", 4, 15, 250, 0)] * 2)
        args.profile = "foreground"
        with self.assertRaisesRegex(ValueError, "requires screen"):
            trials(args)
        a = dict(fps=120, p99=10, cpu_ms=2)
        self.assertFalse(gains(a, dict(a, fps=125)))
        self.assertEqual(gains(a, dict(a, fps=126)), {"fps"})
        from unittest.mock import patch
        args.compare = ["before", "after"]
        with patch("mac_benchmark.check_gain") as check:
            self.assertEqual(trials(args), [("metal", 4, 15, 250, 0)])
            check.assert_called_once_with("before", "after", "metal")
        self.assertTrue(gains(a, dict(a, p99=9)))
        self.assertTrue(gains(a, dict(a, cpu_ms=1.8)))
        self.assertFalse(gains(a, dict(a, cpu_ms=1.7, fps=118)))
        self.assertFalse(gains(a, dict(a, fps=130, p99=10.4)))

    def test_exact_frame_and_clock(self):
        (self.path / "stages.bin").write_bytes(b"".join(
            struct.pack("<7Q", row[0], 0, 0, 10, 2000010, 0, 1100000)
            for row in self.rows
        ))
        d = self.check_rows()
        self.assertEqual(d["stages"]["acquire_wait"]["mean"], 2)
        self.assertEqual(d["first_press"]["mean"], 3)
        self.assertEqual((d["move"]["p99"], d["press"]["mean"]), (5, 3))
        self.assertTrue(d["eligible"])

    def test_visible_stage_cost_requires_submission(self):
        (self.path / "stages.bin").write_bytes(b"".join(
            struct.pack("<7Q", row[0], 0, 0, 0, 0, 0, 0 if i == 0 else 1000)
            for i, row in enumerate(self.rows)
        ))
        with self.assertRaisesRegex(ValueError, "Mismatched CPU evidence"):
            self.check_rows()
        self.rows[0][7] = 0
        result = self.check_rows()
        self.assertEqual(result["stages"]["thread_cpu"]["n"], 2)
        self.assertEqual(result["receipts"]["incomplete"], 1)

    def test_sensor_interval(self):
        from mac_frequency import windows

        self.check_rows()
        self.path.with_suffix(".power").write_text("AC Power")
        self.path.with_suffix(".csv").write_text(
            "ns,mhz,temp,thermal\n1000000000,900,66,0\n2000000000,920,65,0\n"
        )
        (window,) = windows(self.path, 1)
        self.assertEqual(window["frame"], [4, 4])
        self.assertEqual(window["move"], [5])
        self.assertEqual(window["press"], [])
        self.path.with_suffix(".power").write_text("AC Power Battery Power")
        with self.assertRaises(ValueError):
            list(windows(self.path, 1))

    def test_duplicate_and_missing(self):
        self.display[2][3] = self.display[1][3]
        d = self.check_rows()
        self.assertEqual(d["receipts"]["ambiguous"], 2)
        self.assertFalse(d["eligible"])
        self.display.pop()
        self.assertEqual(self.check_rows()["press"]["n"], 0)

    def test_zero_and_no_attack(self):
        self.display[1][3] = 0
        self.rows[2][13] = 0
        d = self.check_rows()
        self.assertEqual(d["receipts"]["zero"], 1)
        self.assertEqual(d["press"]["lost"]["no_unique_command"], 1)
        self.assertEqual(d["move"]["n"], 0)

    def test_focus_loss(self):
        self.rows[1][9] = 0
        with self.assertRaises(ValueError):
            self.check_rows()

    def test_long_plan(self):
        events = list(actions(600, False))
        self.assertEqual(sum(a == 100 for _, a in events), 1196)
        self.assertEqual(sum(a < 100 for _, a in events), 29900)
        self.assertEqual(
            [a for a, *_ in matrix("long")][-4:], ["metal", "vulkan", "vulkan", "metal"]
        )


class MatchedTrials(unittest.TestCase):
    def test_frequency_and_thermal_gates_without_reuse(self):
        from mac_frequency import match

        a = {"mhz": 1000, "state": 0, "temp": 65}
        b = dict(a, mhz=1030)
        self.assertEqual(list(match([[a, a], [b]])), [[a, b]])
        for invalid in (dict(b, mhz=1031), dict(b, temp=69), dict(b, state=1)):
            self.assertFalse(list(match([[a], [invalid]])))
        self.assertFalse(list(match([[a], [b], [dict(a, mhz=990)]])))

    def test_quiet_preflight(self):
        from mac_benchmark import quiet_host

        self.assertTrue(quiet_host([(12, 9)] * 5))
        for bad in (
            [(16, 8)] * 5,
            [(10, -1)] * 5,
            [(8, 0)] * 4,
            [(9, 1)] * 4 + [(26, 1)],
            [(10, 40)] * 5,
        ):
            self.assertFalse(quiet_host(bad))

    def test_pass_windows(self):
        from mac_pass_cost import costs

        with tempfile.TemporaryDirectory() as tmp:
            trial = Path(tmp) / "trial"
            trial.mkdir()
            (trial / "events.txt").write_text("100 0")
            (trial / "client.log").write_text(
                "METAL_PASS world 0 800000 100\n"
                "METAL_PASS world 0 1200000 200\n"
                "METAL_PASS bloom 320 100000 300\n"
                "METAL_PASS hud 0 800000 301\n"
            )
            csv = trial.with_suffix(".csv")
            csv.write_text("ns,mhz\n0,0\n100,400\n200,500\n300,1100\n2000000300,400\n")
            result = costs(trial, 3)
            self.assertEqual(set(result), {("low", "world"), ("high", "bloom_320")})
            self.assertEqual(result["low", "world"]["mean"], 1.2)
            csv.write_text("ns,mhz\n300,500\n200,500\n")
            with self.assertRaisesRegex(ValueError, "non-monotonic"):
                costs(trial, 3)

    def test_probe_isolation(self):
        from mac_benchmark import mode_for_trial

        self.assertEqual(list(matrix("guard")), [("vulkan", 4, 10, 250, 0)] * 2)
        self.assertEqual([mode_for_trial("guard", i) for i in range(2)], [2, 2])
        with self.assertRaises(ValueError):
            list(matrix("images"))
        self.assertEqual(list(matrix("passes")), [("metal", 4, 90, 250, 0)])
        self.assertEqual([mode_for_trial("matched", i) for i in range(4)], [0] * 4)

    def test_backend_order(self):
        self.assertEqual(
            list(matrix("matched")),
            [(api, 4, 600, 250, 0) for api in ("metal", "vulkan", "vulkan", "metal")],
        )
