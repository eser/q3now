# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Windows relative motion for focused, opt-in presentation trials."""
import ctypes as ct
import csv
import re
import time


RATES = {'fixed': 50, 'sweep': 50, '125hz': 125, '500hz': 500, 'dense': 1000, 'irregular': None}


def schedule(probe, pattern='fixed'):
    # Keep the original 50 Hz sequence as the baseline. Offset successive
    # half-sweeps to cover four phases of a 250 FPS frame in the phase test.
    for minute in range(1 if probe else 10):
        if pattern == 'irregular':
            # 200 ms per group, rapid reversals separated by a pause.
            for group in range(40):
                for offset, dx in zip((0, 13, 31, 46, 72, 91, 104, 131), (1, -4, 2, 1, -3, 5, -6, 4)):
                    yield minute * 60000 + 1000 + group * 200 + offset, dx
            continue
        if RATES[pattern] > 50:
            period = 1000 // RATES[pattern]
            for step in range(0, 8000, period):
                yield minute * 60000 + 1000 + step, 1 if step % 400 < 200 else -1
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


def anchor(client, log, *, thread=False):
    deadline = time.monotonic() + 90
    with log.open('rb') as stream:
        data = b''
        while client.poll() is None and time.monotonic() < deadline:
            data += stream.read()
            match = re.search(rb'frame clock v1: qpc=(\d+) hz=(\d+)\s', data)
            if thread:
                tid = re.search(rb'frame clock v1: qpc=\d+ hz=\d+ tid=(\d+)\s', data)
                if tid:
                    return int(tid[1])
                if match and b'\n' in data[match.start():]:
                    raise RuntimeError('Rebuild Wired with main thread ID support')
            elif match:
                return tuple(map(int, match.groups()))
            data = data[-128:]
            time.sleep(.02)
    raise RuntimeError('No live QPC anchor for mouse replay')


def aim_fire_schedule(seconds=90):
    """Balanced sweeps, flicks and pauses. Shift presses across frame phases."""
    for cycle in range((seconds - 2) // 2):
        start = 1000 + 2000 * cycle
        actions = []
        for step in range(100):
            dx = 7 if step % 25 < 3 else 1
            actions.append((start + 16 * step, 'move', dx if step % 50 < 25 else -dx))
        for offset in (103, 604, 1105, 1702):
            down = start + offset
            actions.extend([(down, 'down', 0), (down + 40, 'up', 0)])
        yield from sorted(actions)


def aim_fire_ticks(path, seconds=90):
    with path.open() as trace:
        rows = list(csv.DictReader(trace))
    if [(int(r['offset_ms']), r['kind'], int(r['dx'])) for r in rows] != list(aim_fire_schedule(seconds)):
        raise ValueError('Incomplete aim and fire schedule')
    ticks = [int(r['qpc']) for r in rows]
    if any(b <= a for a, b in zip(ticks, ticks[1:])):
        raise ValueError('Unordered input timestamps')
    return tuple([int(r['qpc']) for r in rows if r['kind'] == kind] for kind in ('move', 'down'))


def replay(client, log, probe, pattern='fixed', *, aim_fire=False, aim_seconds=90):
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
    if aim_fire:
        held = False
        flags = {'move': 0x2001, 'down': 0x0002, 'up': 0x0004}
        try:
            with log.with_suffix('.aim.csv').open('x') as trace:
                trace.write('offset_ms,kind,dx,qpc,late_ms\n')
                for offset, kind, dx in aim_fire_schedule(aim_seconds):
                    target = start + offset * hz // 1000
                    while True:
                        if client.poll() is not None:
                            raise RuntimeError('Client exited during aim replay')
                        query(ct.byref(tick))
                        remaining = (target - tick.value) / hz
                        if remaining <= 0:
                            break
                        time.sleep(remaining)
                    pid.value = 0
                    user.GetWindowThreadProcessId(user.GetForegroundWindow(), ct.byref(pid))
                    if pid.value != client.pid or remaining < -.02:
                        raise RuntimeError(f'Lost focus or missed input deadline at {offset} ms')
                    event.mouse.dx, event.mouse.flags = dx, flags[kind]
                    if user.SendInput(1, ct.byref(event), ct.sizeof(event)) != 1:
                        raise ct.WinError(ct.get_last_error())
                    if kind != 'move':
                        held = kind == 'down'
                    trace.write(f'{offset},{kind},{dx},{tick.value},{-remaining * 1000:.4f}\n')
                    if kind == 'up':
                        trace.flush()
        finally:
            if held:
                event.mouse.dx, event.mouse.flags = 0, flags['up']
                if user.SendInput(1, ct.byref(event), ct.sizeof(event)) != 1:
                    raise ct.WinError(ct.get_last_error())
        moves, presses = aim_fire_ticks(log.with_suffix('.aim.csv'), aim_seconds)
        return dict(source='Windows SendInput', pattern='aim-fire', events=len(moves), presses=len(presses))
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
                rate_hz=RATES[pattern])
