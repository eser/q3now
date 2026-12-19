# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Windows relative motion for focused, opt-in presentation trials."""
import ctypes as ct
import csv
import re
import time


def schedule(probe, pattern='fixed'):
    # Keep the original 50 Hz sequence as the baseline. Offset successive
    # half-sweeps to cover four phases of a 250 FPS frame in the phase test.
    for minute in range(1 if probe else 10):
        if pattern == 'dense':
            for step in range(8000):
                yield minute * 60000 + 1000 + step, 1 if step % 200 < 100 else -1
            continue
        for step in range(400):
            phase = (step // 25) % 4 if pattern == 'sweep' else 0
            yield minute * 60000 + 1000 + step * 20 + phase, 2 if step % 50 < 25 else -2


def read_ticks(path, probe, pattern='fixed'):
    with path.open() as trace:
        rows = list(csv.DictReader(trace))
    if [(int(r['offset_ms']), int(r['dx'])) for r in rows] != list(schedule(probe, pattern)):
        raise ValueError('Unexpected mouse replay sequence')
    ticks = [int(r['qpc']) for r in rows]
    if any(b <= a for a, b in zip(ticks, ticks[1:])):
        raise ValueError('Unordered mouse replay timestamps')
    return ticks


def anchor(client, log):
    deadline = time.monotonic() + 90
    with log.open('rb') as stream:
        data = b''
        while client.poll() is None and time.monotonic() < deadline:
            data += stream.read()
            match = re.search(rb'frame clock v1: qpc=(\d+) hz=(\d+)\s', data)
            if match:
                return tuple(map(int, match.groups()))
            data = data[-128:]
            time.sleep(.02)
    raise RuntimeError('No live QPC anchor for mouse replay')


def replay(client, log, probe, pattern='fixed'):
    # INPUT with its largest union member (MOUSEINPUT), native pointer alignment.
    class MouseInput(ct.Structure):
        _fields_ = [('dx', ct.c_long), ('dy', ct.c_long), ('data', ct.c_ulong),
                    ('flags', ct.c_ulong), ('time', ct.c_ulong), ('extra', ct.c_size_t)]

    class Input(ct.Structure):
        _fields_ = [('kind', ct.c_ulong), ('mouse', MouseInput)]

    user = ct.WinDLL('user32', use_last_error=True)
    user.GetForegroundWindow.restype = ct.c_void_p
    user.GetWindowThreadProcessId.argtypes = [ct.c_void_p, ct.POINTER(ct.c_ulong)]
    query = ct.windll.kernel32.QueryPerformanceCounter
    tick = ct.c_longlong()
    pid = ct.c_ulong()
    event = Input(0, MouseInput(0, 0, 0, 0x0001 | 0x2000))  # MOVE | MOVE_NOCOALESCE
    start, hz = anchor(client, log)
    with log.with_suffix('.motion.csv').open('x') as trace:
        trace.write('offset_ms,dx,qpc,late_ms\n')
        for count, (offset, dx) in enumerate(schedule(probe, pattern), 1):
            target = start + offset * hz // 1000
            while True:
                if client.poll() is not None:
                    raise RuntimeError('Client exited during mouse replay')
                query(ct.byref(tick))
                remaining = (target - tick.value) / hz
                if remaining <= 0:
                    break
                time.sleep(min(remaining, .5))
            pid.value = 0
            user.GetWindowThreadProcessId(user.GetForegroundWindow(), ct.byref(pid))
            if pid.value != client.pid or remaining < -.02:
                raise RuntimeError(f'Lost focus or missed mouse deadline at {offset} ms')
            event.mouse.dx = dx
            if user.SendInput(1, ct.byref(event), ct.sizeof(event)) != 1:
                raise ct.WinError(ct.get_last_error())
            trace.write(f'{offset},{dx},{tick.value},{-remaining * 1000:.4f}\n')
            if offset % 60000 in (8980, 8983, 8999):
                trace.flush()
    return dict(source='Windows SendInput', events=count, pattern=pattern,
                rate_hz=1000 if pattern == 'dense' else 50)
