# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from render_profile import gpu_passes, page_costs, metrics, regressions, verify_sweep
from lib.frame_interval_evidence import exact_frame_intervals

from lib.frame_interval_evidence import EvidenceError, completed_frame_intervals


def epoch(counts, interval_ns=3_000_000, tail_hitch=False):
    rows = []
    for index, endpoints in enumerate(counts):
        count = endpoints - (index == 0)
        histogram = [0] * 33
        histogram[min(32, interval_ns // 250000)] = count
        total, peak = count * interval_ns, interval_ns if count else 0
        over = count if interval_ns > 4_000_000 else 0
        if tail_hitch and index == len(counts) - 1:
            histogram[min(32, interval_ns // 250000)] -= 1
            histogram[20] += 1
            total += 5_000_000 - interval_ns
            peak = 5_000_000
            over += 1
        bucket = index + 7  # Epoch need not be the first since engine startup.
        rows.extend([
            f"frame intervals v1: bucket={bucket} count={count} invalid=0 total_ns={total} max_ns={peak} gt4ms={over} bins=" + ','.join(map(str, histogram)),
            f"frame trace ({endpoints}f): bucket={bucket} count={endpoints} valid={endpoints} cpu_work_total={endpoints * 2000}us scr_end_total={endpoints * 1000}us",
        ])
    rows.append(f"frame trace end v1: bucket={6 + len(counts)} frames={sum(counts)}")
    return rows


class CompletedFrameEpochTests(unittest.TestCase):
    def test_exact_intervals(self):
        rows = epoch([101], 9_000_000)
        rows.insert(1, "frame samples v1: bucket=7 first=0 ns=" + ",".join(["9000000"] * 100))
        samples = exact_frame_intervals(rows)
        self.assertEqual(metrics(samples)["p99_ms"], 9)
        pairs = [4_000_000, 16_000_000] * 50
        self.assertEqual(metrics(pairs)["median_step_ms"], 12)
        self.assertEqual(metrics(sorted(pairs))["median_step_ms"], 0)
        baseline = {"scene": metrics(samples)}
        samples[-2:] = [10_000_000] * 2
        self.assertEqual(len(regressions(baseline, {"scene": metrics(samples)})), 1)
        self.assertFalse(regressions(baseline, baseline))
        for bad in (rows[:1] + rows[2:], rows[:2] + rows[1:], [r.replace("first=0", "first=1") for r in rows]):
            with self.assertRaises(EvidenceError):
                exact_frame_intervals(bad)

    def test_sweep_work_inside_window(self):
        page = "gpu-pass v1: pass=irradiance work=strip scope=compute_copy valid=1 ns=500\n"
        verify_sweep("refill_run1", "START_BENCH\n" + page * 45 + "END_BENCH")
        with self.assertRaises(ValueError):
            verify_sweep("refill_run1", page + "START_BENCH\n" + page * 44 + "END_BENCH")
        sample = "shadow-work backend=Metal faces=24 hits=0\n"
        verify_sweep("moving4_run2", "START_BENCH\n" + sample + "END_BENCH")
        with self.assertRaises(ValueError):
            verify_sweep("moving4_run2", "START_BENCH\n" + sample.replace("hits=0", "hits=1") + sample + "END_BENCH")

    def test_page_costs_separate_remix_and_shading(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            log = root / "refill_run0.log"
            page = "gpu-pass v1: pass=irradiance work=strip scope=compute_copy valid=1 ns=500000\n"
            cold = (page.replace("compute_copy", "compute") + page) * 9
            warm = page.replace("strip", "remix") * 45
            log.write_text(cold + "START_BENCH\n" + warm + "END_BENCH")
            costs = page_costs(root)
            self.assertEqual(costs["initial"][0]["gpu_ms_per_page"], 1)
            self.assertEqual(costs["mix"][0]["remixes"], 45)
            log.write_text(cold.replace("valid=1", "valid=0", 1) + "START_BENCH\n" + warm + "END_BENCH")
            self.assertIsNone(page_costs(root)["initial"][0]["gpu_ms_per_page"])

    def test_gpu_pass_scopes_and_missing_samples(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'moving1_run0.log').write_text(
                'gpu-pass v1: pass=shadow work=depth scope=stages valid=1 ns=500000\n'
                'gpu-pass v1: pass=shadow work=depth scope=stages valid=0 ns=0\n'
                'gpu-pass v1: pass=shadow work=depth scope=window_mean valid=1 ns=900000\n')
            passes = gpu_passes(root)
            self.assertEqual(passes['shadow/depth/stages'],
                             dict(samples=1, unavailable=1, median_ms=0.5))
            self.assertEqual(passes['shadow/depth/window_mean']['median_ms'], 0.9)

    def test_full_and_partial_epochs(self):
        for counts in ([200, 200], [200, 37], [200, 1], [37]):
            with self.subTest(counts=counts):
                summary = completed_frame_intervals(epoch(counts))
                self.assertEqual(summary['count'], sum(counts) - 1)
                self.assertEqual(summary['frames'], sum(counts))
                self.assertEqual(summary['final_bucket_frames'], counts[-1])
                self.assertEqual(summary['gt4ms_count'], 0)

    def test_hitch_in_partial_tail_is_preserved(self):
        summary = completed_frame_intervals(epoch([200, 37], tail_hitch=True))
        self.assertEqual(summary['gt4ms_count'], 1)
        self.assertEqual(summary['max_ns'], 5_000_000)

    def test_actual_duration_not_log_or_requested_duration(self):
        completed_frame_intervals(epoch([200] * 51), minimum_seconds=30)
        with self.assertRaisesRegex(EvidenceError, 'too short'):
            completed_frame_intervals(epoch([200] * 50), minimum_seconds=30)

    def test_reject_incomplete_or_corrupt_epoch(self):
        good = epoch([200, 37])
        mutations = [
            [], good[:-1], good[:-2] + good[-1:], good[1:],
            [good[0]] + good, good + [good[-1]], good + [good[0]],
            good[:-1] + [good[-1].replace('frames=237', 'frames=238')],
            good[:-1] + [good[-1].replace('bucket=8', 'bucket=9')],
            [line.replace('valid=37', 'valid=36') for line in good],
            [line.replace('invalid=0', 'invalid=1') for line in good],
            [line.replace('frame trace (37f)', 'frame trace (200f)') for line in good],
            [line.replace('max_ns=3000000', 'max_ns=not-a-time') for line in good],
            epoch([37, 200]), epoch([201]), epoch([1]),
            epoch([200, 37]) + epoch([200, 37]),
        ]
        for rows in mutations:
            with self.subTest(rows=rows):
                with self.assertRaises(EvidenceError):
                    completed_frame_intervals(rows)


if __name__ == '__main__':
    unittest.main()
