#!/usr/bin/env python3
"""Runs the game (native/Main, built by haxe build.hxml) on this display, presses keys and clicks at given times, and saves screenshots.

    python3 run.py [--seconds N] [--at SECONDS ACTION]... [-- program arguments]

Each --at acts SECONDS after the program starts. ACTION is one of:
    shot:NAME      saves the whole display (1280 x 720) as shots/NAME.png
    key:KEY        presses and releases a key (a, d, Escape, Return, space, Left, Up, q, p)
    down:KEY       holds a key down until an up:KEY, or the run's end
    up:KEY         releases a key held down
    click:X,Y      moves the mouse to X,Y in display pixels and clicks the left button
    move:X,Y       moves the mouse to X,Y

The program is run from this directory with the arguments after --, what it prints is printed, and it is stopped after --seconds
(by default a second after the last action) unless it ends first. The last line says how it ended: its exit code, or the signal it
was stopped by. A key still held down at the end is released, so the next run doesn't start with it held.

    python3 run.py --at 3 shot:title --at 3.5 click:640,400 --at 6 down:d --at 7.5 up:d --at 7.5 shot:moving -- --enemies=20 --seed=1
"""
import argparse
import signal
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent


def act(action):
    kind, _, value = action.partition(':')
    if kind == 'shot':
        (HERE / 'shots').mkdir(exist_ok=True)
        subprocess.run(['import', '-window', 'root', str(HERE / 'shots' / f'{value}.png')], check=True)
        print(f'run.py: saved shots/{value}.png', flush=True)
    elif kind in ('key', 'down', 'up'):
        if kind == 'key':
            subprocess.run(['xdotool', 'keydown', value], check=True)
            time.sleep(0.2)
            subprocess.run(['xdotool', 'keyup', value], check=True)
        else:
            subprocess.run(['xdotool', 'keydown' if kind == 'down' else 'keyup', value], check=True)
    elif kind in ('click', 'move'):
        x, y = value.split(',')
        subprocess.run(['xdotool', 'mousemove', x, y], check=True)
        if kind == 'click':
            subprocess.run(['xdotool', 'mousedown', '1'], check=True)
            time.sleep(0.2)
            subprocess.run(['xdotool', 'mouseup', '1'], check=True)
    else:
        sys.exit(f'run.py: {action}: an action is shot:NAME, key:KEY, down:KEY, up:KEY, click:X,Y or move:X,Y')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--seconds', type=float)
    parser.add_argument('--at', nargs=2, action='append', default=[], metavar=('SECONDS', 'ACTION'))
    parser.add_argument('arguments', nargs='*')
    args = parser.parse_args()
    steps = sorted((float(seconds), action) for seconds, action in args.at)
    for _, action in steps:
        if action.partition(':')[0] not in ('shot', 'key', 'down', 'up', 'click', 'move'):
            sys.exit(f'run.py: {action}: an action is shot:NAME, key:KEY, down:KEY, up:KEY, click:X,Y or move:X,Y')
    end = args.seconds if args.seconds is not None else (steps[-1][0] + 1 if steps else 10)
    program = HERE / 'native/Main'
    if not program.exists():
        sys.exit('run.py: native/Main is not built; build it with haxe build.hxml')
    process = subprocess.Popen([str(program)] + args.arguments, cwd=HERE)
    start = time.monotonic()
    try:
        for seconds, action in steps:
            while process.poll() is None and time.monotonic() - start < seconds:
                time.sleep(0.05)
            if process.poll() is not None:
                break
            act(action)
        while process.poll() is None and time.monotonic() - start < end:
            time.sleep(0.05)
    finally:
        for _, action in steps:
            if action.startswith('down:'):
                subprocess.run(['xdotool', 'keyup', action[5:]])
        stopped = process.poll() is None
        if stopped:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    code = process.returncode
    if stopped:
        print(f'run.py: stopped after {end:g} seconds', flush=True)
    elif code < 0:
        print(f'run.py: the program was ended by {signal.Signals(-code).name} after {time.monotonic() - start:.1f} seconds', flush=True)
    else:
        print(f'run.py: the program exited with {code} after {time.monotonic() - start:.1f} seconds', flush=True)


main()
