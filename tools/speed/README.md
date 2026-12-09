# Speed

`tools/gen_speed.py` measures helix-raylib against raylib C, Godot, three.js, Lime, helix-legacy and Gyre (a node each and one batch, in the UI and in a 2D layer) on the same two applications and
writes the numbers into `docs/speed.json`, and `docs/benchmarks.md`'s speed tables and charts. `gen_speed.py --help` has the command
line.

## The applications

Each contender's are in `contenders/<name>/`.

- **bunnymark**: raylib's `textures_bunnymark`. 800 x 450, the 32 x 32 `wabbit_alpha.png`, without a counter bar. Every bunny spawns from
  the same xorshift32 seed (2463534242): x in [0, 768], y in [40, 418], a speed of rnd(-250, 250) / 60 a frame on each axis, a color of
  (rnd(50, 240), rnd(80, 240), rnd(100, 240), 255). The update and the bounce are raylib's, and positions are truncated to whole pixels
  as raylib draws them. Options: `count=N`, or `incrementCount=N` with `startCount=M`. Gyre's bunnies (`gyre`) are `UiImage` nodes in
  its scene's UI, each moved in `update` (engines/gyre/RENDERER.md). `gyre-batch` draws the same bunnies with one `UiImageBatch`, each
  bunny a quad whose position and tint the application writes into the batch's arrays, its anchor at the top left as raylib draws a
  texture. `gyre-2d` draws them in a 2D layer whose camera isn't moved, so a unit is a design pixel from the window's top left: each
  bunny a `Sprite2d` anchored at its top left. `gyre-2d-batch` draws them with one `SpriteBatch2d` in such a layer, as `gyre-batch`
  draws them in the UI. Every Gyre contender opens its window with vsync off (`ApplicationOptions.vsync`).
- **robots**: raylib's `models_animation`, many at once. 1280 x 720, `robot.glb` (7218 vertices, 43 bones), count robots in a grid of
  ceil(sqrt(count)) columns at a spacing of 4, the camera at (0, 0.9w, 0.9w) looking at (0, 1.5, 0) with a 45 degree field of view
  where w is the columns times 4, each robot posed at frame (frame + 1 + i * 5) % frameCount of the first animation, drawn unlit.
  Option: `count=N`.

Both assets originate from raylib's own release, which `tools/test_raylib_parity.py` fetches and pins, so the binaries aren't stored here.

## The measure

A `count=N` run draws 120 frames to warm up, then times 600: the mean and the 95th percentile of the frame-to-frame times, printed as one
JSON line with `"contender"`, `mean_ms` and `p95_ms`. An `incrementCount=N` run starts at `startCount=M` bunnies (N without it) and adds
N every 60 frames while those averaged 59 frames a second or better, and prints the largest count that was sustained as `max_count`.
`gen_speed.py` ramps by 1000 from 1000. With `--ramp-start` it starts at half the row's last `max_count`, since the frames below it are
far faster than 59 a second, and from 1000 again when it didn't sustain that: a ramp takes 12 to 27% less time. Each cell in the tables
is the median over the runs (three by default), the runs taken round-robin over every application and count so a drift in the machine
spreads over all of them.

Pages run in Chromium with its frame rate cap lifted, on ANGLE over Vulkan or over GL. Native applications run in windows with vsync off.
three.js's native application is its page in Electron (`contenders/three/electron/main.cjs`), run by `run_page.cjs --electron`. By
default both run headless: the pages in headless Chromium, the native applications on a private display with software GL (not
representative, and the tool states so, and won't write them). `--headed` runs the native applications on the real display, and the pages
over GL in a window.

## When it runs

When requested, never in CI. Without a contender named, a run takes helix-raylib, raylib C as the control (`--no-control` omits it, and
the run then doesn't write anything), and each other contender whose rows are missing or whose pinned version changed; `--all` takes
every contender and the pages over Vulkan and GL. `--write` first checks the machine is quiet (its load, and a pinned loop's time, which
a CPU throttled by its firmware slows), and after the run that the control stayed within 20% of its last rows.

## Sizes

A page's size is every file it fetched but the assets (`.png`, `.glb`, Emscripten's `.data`, Godot's `.pck`), raw, gzip -9 and brotli
-q 11. three.js's is also its page bundled and minified with esbuild, the size a three.js game ships. A native application's size is its
binary stripped, and Electron's is its files as installed, with the page bundled.

## Toolchains

Located, never fetched, and a contender whose toolchain is missing is skipped with one line: Emscripten (`EMSDK`, `HELIX_EMSDK` or
`~/toolchains/emsdk`), Godot's binary (`HELIX_GODOT`, `godot` on PATH, or `~/toolchains/godot/Godot_v<version>-stable_linux.x86_64`),
helix-legacy's checkout (`HELIX_LEGACY`, or `../helix-legacy`), npm for three.js, esbuild and Electron (installed into
`build/speed/three/npm` at the versions `dependencies.json`'s `speed` entry pins), `brotli` for the brotli sizes.
