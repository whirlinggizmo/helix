#!/usr/bin/env python3
"""Measures Gyre's action RPG crowd (tools/speed/contenders/gyre/crowd): monsters walking at a player over a mesh level, each a body with a skinned
robot, the player's sword sweeping them each frame. It builds the page and the native application, runs each at the counts given, and
prints, for each run, the frame-to-frame time and where a frame's time goes (Application.performance's means over the timed frames).

Both the page and the native application run without --page or --native; the counts are 100, 300 and 600 without any. The page runs in
headless Chromium on the GPU; the native application on a private display with software GL, whose drawing times aren't representative
(its collision, animation and skinning times are), or with --headed in a window on the real display. Each run's line is appended to
build/speed/crowd.jsonl."""
import json
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent / 'speed'
sys.path.insert(0, str(HERE.parent))
import gen_speed  # noqa: E402

COUNTS = [100, 300, 600]
OUT = gen_speed.OUT / 'gyre/crowd'


def build(page, native):
    """The page and the native application, the robot beside each."""
    import native_build
    import pins as repo_pins
    import sdl3
    repo_pins.use_haxelib()
    if native:
        repo_pins.check_hxcpp()
    env = native_build.env(sdl3.find() if native else None)
    robot = gen_speed.raylib_source() / 'examples/models/resources/models/gltf/robot.glb'
    common = ['-lib', 'helix-gyre', '-cp', HERE / 'contenders/gyre/crowd', '-main', 'Main', '-D', 'helix-company=helix', '-D', 'helix-product=speed-gyre-crowd',
              '-dce', 'full', '-D', 'analyzer-optimize']
    if page:
        gen_speed.say('building the crowd page')
        gen_speed.write_page(OUT / 'web', 'gyre crowd', 1280, 720)
        gen_speed.haxe(common + ['-js', OUT / 'web/app.js'], env)
        (OUT / 'web/robot.glb').write_bytes(robot.read_bytes())
    if native:
        gen_speed.say('building the crowd natively')
        gen_speed.haxe(common + ['-D', f'HXCPP_COMPILE_THREADS={os.cpu_count() or 4}', '-cpp', OUT / 'native-gl'], env)
        (OUT / 'native-gl/robot.glb').write_bytes(robot.read_bytes())


def report(where, count, result, problem):
    """A run's line printed and recorded."""
    line = {'where': where, 'count': count, 'result': result, 'problem': None if result else problem}
    with open(gen_speed.OUT / 'crowd.jsonl', 'a') as file:
        file.write(json.dumps(line) + '\n')
    if not result:
        print(f'{where} {count}: no result: {problem}')
        return
    p = result['performance']
    print(f"{where} {count}: {result['mean_ms']:.2f} ms mean, {result['p95_ms']:.2f} p95 | frame {p['frameTime']:.2f} = update {p['updateTime']:.2f}"
          f" + physics {p['physicsTime']:.2f} + animation {p['animationTime']:.2f} + skinning {p['skinningTime']:.2f} + draw {p['drawTime']:.2f}"
          f" + present {p['presentTime']:.2f} | {p['bodyCount']:.0f} bodies, {p['triangleTestCount']:.0f} triangle tests, {p['colliderTestCount']:.0f} collider tests,"
          f" {p['drawCount']:.0f} draws, {p['boneCount']:.0f} bones")


def main():
    import cli
    parser = cli.parser(__doc__)
    cli.runs(parser)
    parser.add_argument('--angle', choices=['vulkan', 'gl'], default='vulkan', help='what ANGLE draws the page over (default vulkan)')
    parser.add_argument('--browser', default='', help="a Chromium to run the page in (default Playwright's own)")
    parser.add_argument('--no-build', action='store_true', help='run what was built before')
    parser.add_argument('counts', nargs='*', type=int, metavar='COUNT', help='the monsters of each run (default 100, 300 and 600)')
    a = parser.parse_args()
    native, page = cli.targets(a)
    headed, no_build, angle, browser = a.headed, a.no_build, a.angle, a.browser
    counts = a.counts or COUNTS
    if not no_build:
        build(page, native)
    if page:
        for count in counts:
            result, printed = gen_speed.run_page(browser, OUT / 'web', f'count={count}', angle, (1280, 720), f'count={count}', headed and angle == 'gl')
            report(f'page-{angle}', count, result, printed.get('errors'))
    if native:
        def every(display):
            for count in counts:
                result, tail = gen_speed.run_native([str(OUT / 'native-gl/Main')] + gen_speed.options(f'count={count}'), OUT / 'native-gl', display,
                                                    f'count={count}', 'native-gl')
                report('native-gl' + ('' if headed else ' (software GL)'), count, result, tail)
        if headed:
            every(dict(os.environ))
        else:
            from private_display import private_display
            with private_display() as display:
                every(display)


if __name__ == '__main__':
    main()
