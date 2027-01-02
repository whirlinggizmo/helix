# Benchmarks

How fast helix-raylib draws and how large its applications are, against raylib C, Godot, three.js, Lime and helix-legacy, and what each
library's features cost a page. Two tools write this page, each its own sections between their markers, from the numbers it stores:

- `tools/gen_speed.py --write`, from `speed.json`: the speed section, its tables and its charts (`benchmarks/*.svg`). It executes when
  requested, never in CI, as a run takes minutes to hours and requires a quiet machine and its display. Without a contender named, it
  times helix-raylib, raylib C as the control, and each other contender whose rows are missing or whose pinned version changed; `--all`
  times them all. Each row records the date it was measured.
- `tools/gen_sizes.py --write`, from `sizes.json`: the web sizes. `helix.py test` checks every build against `sizes.json`: a rung more
  than 1% and 1 KB larger, gzipped, fails.

What they indicate together: helix-raylib's pages are under half of raylib wasm's download, and two fifths to a half of a three.js
game's. On the bunnymark it draws about two and a half times as fast as raylib C in a page and three times natively. three.js's instanced
sprites, one draw a frame, take about two fifths less time than helix-raylib's call of `DrawTexture` a bunny in a page, and a tenth less
in Electron. three.js's sprite a bunny, its usual 2D path, is fifty times slower than helix-raylib. On the robots helix-raylib is two and
a half times as fast as three.js in a page and level with raylib wasm's GPU skinning. Natively it is twice as fast as raylib C, and three
and a half times as fast as three.js in Electron.

## Speed

How fast helix-raylib draws, and how large it is, against raylib C, Godot, three.js, Lime and helix-legacy on the same applications.
Whatever changes helix-raylib's drawing is measured against these numbers.

Measured on coinspinner: an i9-13900HX and an RTX 4080 Laptop GPU, on Linux and X11. Native applications run in windows on the real
display with vsync off. Pages run in headless Chromium 1248 on the GPU, ANGLE over Vulkan, with its frame rate cap lifted. A frame's time
is the mean of 600 frames after 120 warming up, and each cell is the median of three runs. At 16.7 ms a frame an application runs at 60
fps, and at 33.3 ms at 30 fps.

### The bunnymark

raylib's `textures_bunnymark`, the same application in each: bunnies of one 32 x 32 texture bouncing in an 800 x 450 window, each spawned
from the same seed, so every application draws the same frames. The example's counter bar is omitted. Each contender's application is in
`tools/speed/contenders/`.

The most held is the largest count, rising by 1000 every second, whose frames averaged 59 fps or better. A single slow frame ends it,
so it is the noisier measure. Size is every file of the application's code a page fetches, gzipped, without the bunny's texture, or the
native application stripped. three.js's size is its page bundled and minified with esbuild, which is what a three.js game ships, with the
size as served (its modules unminified) beside it.

![The bunnymark's frame time at 200k bunnies](benchmarks/bunnymark-speed.svg)

![The bunnymark's size](benchmarks/bunnymark-size.svg)

Frame time in ms:

<!-- gen_speed: bunnymark -->
| application | where | 10k | 50k | 100k | 150k | 200k | most held | size |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **helix-raylib** | page, WebGL2 (2026-12-08) | 0.28 | 1.01 | 2.01 | 3.80 | 4.52 | 574k | 54.7 KB |
| raylib C 5.5 | page, wasm, WebGL1 | 0.64 | 3.02 | 5.93 | 9.62 | 12.42 | 271k | 119.1 KB |
| Godot 4.7.2, MultiMesh | page, wasm, WebGL2 (2026-11-13) | 9.71 | 45.43 | 89.35 | 133.76 |  | 17k | 10,125.4 KB |
| Godot 4.7.2, a Sprite2D each | page, wasm, WebGL2 (2026-11-13) | 19.05 | 93.97 | 186.54 | 282.36 | 376.07 | 8k | 10,125.4 KB |
| three.js 0.187.0, InstancedMesh | page, WebGL2 (2026-11-13) | 0.13 | 0.52 | 1.00 | 3.15 | 2.90 | 512k | 136.2 KB bundled (422.4 as served) |
| three.js 0.187.0, a Sprite each | page, WebGL2 (2026-11-13) | 10.57 | 55.26 | 110.93 | 167.38 | 227.62 | 16k | 136.2 KB bundled (422.4 as served) |
| Lime 8.3.1 | page, WebGL (2026-11-13) | 0.35 | 3.84 | 5.45 | 7.83 | 11.45 | 287k | 151.2 KB |
| helix-legacy, a Sprite2D each | page, WebGL2 (2026-11-13) | 2.55 | 12.83 | 27.97 | 41.42 | 56.92 | 67k | 83.1 KB |
| Gyre, a UiImage each | page, WebGL2 (2026-12-08) | 0.28 | 1.30 | 3.17 | 4.98 | 6.66 | 360k | 44.9 KB |
| Gyre, one UiImageBatch | page, WebGL2 (2026-12-08) | 0.14 | 0.53 | 0.90 | 1.18 | 1.68 | 1807k | 47.1 KB |
| Gyre, a Sprite2d each | page, WebGL2 | 0.87 | 4.81 | 11.16 | 17.52 | 23.64 | 106k | 50.9 KB |
| Gyre, one SpriteBatch2d | page, WebGL2 | 0.14 | 0.43 | 0.89 | 1.20 | 1.55 | 1795k | 53.0 KB |
| **helix-raylib** | native, GL (2026-11-13) | 0.24 | 0.95 | 1.84 | 2.82 | 3.89 | 681k | 8.0 MB |
| raylib C 5.5 | native, GL (2026-11-13) | 0.76 | 2.96 | 5.83 | 9.03 | 11.81 | 305k | 0.9 MB |
| Godot 4.7.2, MultiMesh | native, GL, Compatibility (2026-11-13) | 1.38 | 6.62 | 13.36 | 20.24 | 27.23 | 118k | 73.5 MB |
| Godot 4.7.2, a Sprite2D each | native, GL, Compatibility (2026-11-13) | 13.27 | 65.41 | 133.89 | 197.46 | 265.38 | 12k | 73.5 MB |
| **helix-raylib** | native, SDL_GPU (Vulkan) (2026-11-13) | 0.24 | 0.93 | 1.89 | 3.10 | 4.92 | 755k | 7.2 MB |
| Godot 4.7.2, MultiMesh | native, Vulkan, Forward+ (2026-11-13) | 1.33 | 5.71 | 11.05 | 16.60 | 23.17 | 145k | 73.5 MB |
| Godot 4.7.2, a Sprite2D each | native, Vulkan, Forward+ (2026-11-13) | 2.28 | 18.32 | 35.15 | 54.07 | 68.78 | 41k | 73.5 MB |
| three.js 0.187.0, InstancedMesh | native, Electron 45.1.0 (2026-11-13) | 0.23 | 0.90 | 1.73 | 2.62 | 3.53 | 512k | 287.3 MB |
| three.js 0.187.0, a Sprite each | native, Electron 45.1.0 (2026-11-13) | 10.55 | 54.51 | 110.08 | 166.00 | 218.72 | 17k | 287.3 MB |
<!-- /gen_speed: bunnymark -->

Godot's `Sprite2D` page past 50k is one run each.

### Animated robots

raylib's `models_animation`, many at once: a grid of the same robot (`robot.glb`, 7218 vertices and 43 bones), each posed by
`UpdateModelAnimation` at its own frame and drawn with `DrawModel`, in a 1280 x 720 window. helix-raylib skins on the GPU. raylib C
performs either: on the CPU, as `UpdateModelAnimation` does by default, or on the GPU with `UpdateModelAnimationBones` and its skinning
shader. three.js skins on the GPU, one `SkinnedMesh` and one `AnimationMixer` a robot. Size omits the robot's file (1.6 MB), which
each application loads.

![The robots' frame time at 400 robots](benchmarks/robots-speed.svg)

![The robots' size](benchmarks/robots-size.svg)

Frame time in ms:

<!-- gen_speed: robots -->
| application | where | 50 | 200 | 400 | size |
|---|---|---:|---:|---:|---:|
| **helix-raylib** | page, WebGL2 (2026-11-13) | 1.95 | 7.72 | 15.27 | 86.8 KB |
| raylib C 5.5, CPU skinning | page, wasm, WebGL1 | 19.05 | 71.72 | 143.79 | 194.6 KB |
| raylib C 5.5, GPU skinning | page, wasm, WebGL1 | 1.97 | 8.04 | 15.90 | 194.3 KB |
| Godot 4.7.2 | page, wasm, WebGL2 (2026-11-13) | 11.63 | 49.94 | 108.89 | 10,125.4 KB |
| three.js 0.187.0 | page, WebGL2 (2026-11-13) | 3.67 | 18.10 | 37.97 | 160.1 KB bundled (459.8 as served) |
| Gyre, a Model3d each | page, WebGL2 | 0.42 | 1.48 | 2.89 | 99.4 KB |
| **helix-raylib** | native, GL (2026-11-13) | 1.75 | 6.70 | 13.74 | 8.8 MB |
| raylib C 5.5, CPU skinning | native, GL | 5.59 | 21.67 | 43.83 | 1.2 MB |
| raylib C 5.5, GPU skinning | native, GL | 3.44 | 14.15 | 27.59 | 1.2 MB |
| Godot 4.7.2 | native, GL, Compatibility (2026-11-13) | 14.95 | 59.02 | 122.95 | 73.5 MB |
| Gyre, a Model3d each | native, GL | 0.41 | 1.15 | 2.36 | 9.3 MB |
| **helix-raylib** | native, SDL_GPU (Vulkan) (2026-11-13) | 1.65 | 6.74 | 13.79 | 8.0 MB |
| three.js 0.187.0 | native, Electron 45.1.0 (2026-11-13) | 7.51 | 26.27 | 48.07 | 287.4 MB |
<!-- /gen_speed: robots -->

### Where they differ

- **Size at game scale:** the bunnymark is a small application. The fair size comparison with three.js is helix-raylib's game rung below,
  a skinned model, textures, a font, audio, input, a save, a shader and a render texture: 134.6 KB gzip, against three's 160 KB bundled
  with its model loader, and a three.js game's UI is the page's DOM, which doesn't cost it anything.
- **three.js on the desktop** is its page in Electron, a window of Chromium's own: the same frames as a page, ANGLE over GL as Chrome's
  default on Linux, and Electron's files as the size.
- **three.js's two bunnymarks:** `InstancedMesh` retains the quad on the GPU and sends a matrix and a color an instance, in one draw. A
  `Sprite` a bunny, its idiomatic 2D path, is one object and one draw each, with a `SpriteMaterial` of its own for its tint.
- **three.js's robots** are each a `SkinnedMesh` with its own skeleton, bone texture and mixer: one bone texture upload and eight draws
  (the robot's meshes) a robot, where helix-raylib poses into one palette texture a frame.
- **raylib's builds:** natively, raylib C is raylib's default release (-O1) with GLFW. In a page it is Emscripten -O3 and WebGL1
  (raylib's default ES2), where helix-raylib is WebGL2 and unminified.
- **Godot's applications** are GDScript. The `Sprite2D` version is the idiomatic one (one manager's `_process` moves every node), and
  MultiMesh is its documented fast path. Its web export has only the Compatibility renderer. It draws at fractional positions, where
  raylib and helix-raylib truncate them to whole pixels.
- **helix-legacy** draws a `Sprite2D` on its stage for each bunny. Its `Batch2d`, the fast path, is internal and not something a game reaches.
- **What ANGLE draws over** changes the page's numbers: see below.

### Pages over GL

ANGLE over GL is Chrome's default on Linux, and the pages execute there as below (`gen_speed.py --angle gl`). A visible window is within
15% of headless over GL. Over Vulkan a visible window loses its WebGL context at startup, every application's, so pages are measured
headless.

<!-- gen_speed: bunnymark-gl -->
| application | where | 10k | 50k | 100k | 150k | 200k | most held | size |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **helix-raylib** | page, WebGL2 | 0.25 | 1.18 | 2.32 | 3.66 | 5.02 | 462k | 51.5 KB |
| raylib C 5.5 | page, wasm, WebGL1 | 0.68 | 3.13 | 6.04 | 9.07 | 12.26 | 272k | 117.5 KB |
| Godot 4.7.2, MultiMesh | page, wasm, WebGL2 | 2.83 | 12.86 | 23.67 | 35.26 | 46.76 | 68k | 10,125.4 KB |
| Godot 4.7.2, a Sprite2D each | page, wasm, WebGL2 | 17.50 | 82.96 | 158.53 | 247.78 | 318.92 | 9k | 10,125.4 KB |
| three.js 0.187.0, InstancedMesh | page, WebGL2 | 0.21 | 0.91 | 1.76 | 2.57 | 3.55 | 512k | 136.2 KB bundled (422.4 as served) |
| three.js 0.187.0, a Sprite each | page, WebGL2 | 10.72 | 54.22 | 108.69 | 163.53 | 222.56 | 16k | 136.2 KB bundled (422.4 as served) |
| Lime 8.3.1 | page, WebGL | 0.73 | 2.04 | 25.44 | 44.14 | 71.97 | 87k | 151.2 KB |
| helix-legacy, a Sprite2D each | page, WebGL2 | 2.58 | 14.15 | 39.76 | 59.44 | 81.83 | 60k | 83.6 KB |
<!-- /gen_speed: bunnymark-gl -->

<!-- gen_speed: robots-gl -->
| application | where | 50 | 200 | 400 | size |
|---|---|---:|---:|---:|---:|
| **helix-raylib** | page, WebGL2 | 3.48 | 17.57 | 27.85 | 86.8 KB |
| raylib C 5.5, CPU skinning | page, wasm, WebGL1 | 6.12 | 23.18 | 47.19 | 193.0 KB |
| raylib C 5.5, GPU skinning | page, wasm, WebGL1 | 2.49 | 9.78 | 18.28 | 192.8 KB |
| Godot 4.7.2 | page, wasm, WebGL2 | 16.79 | 65.08 | 132.27 | 10,125.4 KB |
| three.js 0.187.0 | page, WebGL2 | 7.94 | 26.32 | 48.21 | 160.1 KB bundled (459.8 as served) |
<!-- /gen_speed: robots-gl -->

## Web sizes

Each library has a ladder of applications on it and what it's built on, each constructing only what it uses and adding one feature to the
one before, so a rung's increment is what the feature costs. Every rung is a release browser build (`-dce full`, the analyzer), its
JavaScript unminified, as Haxe alone writes it; sizes in KB.

<!-- gen_sizes -->
Measured from 8cbb05c6 2027-01-01 with Haxe 4.3.7.

### helix-platform

Applications on helix-platform alone (`libs/platform/tests/sizes/`), each constructing only the adapters it uses and adding one to the one before: what a feature costs is its row's increment, gzip; brotli in brackets. The adapters' bytes are counted under their interface.

| rung | adds | raw | gzip (brotli) | increment |
|---|---|---:|---:|---:|
| 1-clear | a window cleared each frame: the window, its events and the GPU | 38.6 | 8.5 (7.6) |  |
| 2-triangle | a triangle drawn: a compiled shader, a buffer and a pipeline | 71.4 | 15.7 (13.7) | +7.2 |
| 3-http | a file downloaded over HTTP | 80.1 | 18.2 (15.8) | +2.5 |
| 4-audio | the file decoded and played as a sound | 93.3 | 20.9 (18.2) | +2.7 |
| 5-image | an image downloaded and decoded into a texture | 96.4 | 21.5 (18.7) | +0.6 |
| 6-filesystem | a file written to the browser's file system and read back | 105.3 | 23.7 (20.5) | +2.2 |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-clear | 2-triangle | 3-http | 4-audio | 5-image | 6-filesystem |
|---|---:|---:|---:|---:|---:|---:|
| platform/graphics | 16.6 | 44.5 | 44.5 | 44.5 | 44.5 | 44.5 |
| haxe metadata | 8.8 | 9.3 | 9.9 | 12.0 | 12.5 | 13.3 |
| std/js | 3.6 | 3.9 | 6.1 | 6.7 | 6.7 | 9.1 |
| platform/audio | 0.0 | 0.0 | 0.0 | 7.7 | 7.7 | 7.7 |
| platform/shared | 4.1 | 5.9 | 5.9 | 5.9 | 6.4 | 6.4 |
| platform/http | 0.0 | 0.0 | 5.5 | 5.5 | 5.5 | 5.5 |
| application | 0.8 | 2.2 | 2.7 | 3.1 | 3.4 | 3.9 |
| platform/events | 3.5 | 3.5 | 3.5 | 3.5 | 3.5 | 3.5 |
| platform/filesystem | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.0 |
| platform/audiodecoder | 0.0 | 0.0 | 0.0 | 2.3 | 2.3 | 2.3 |
| platform | 0.1 | 0.8 | 0.8 | 0.8 | 0.8 | 1.9 |
| platform/imagedecoder | 0.0 | 0.0 | 0.0 | 0.0 | 1.8 | 1.8 |
| std/haxe | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 1.3 |
| platform/window | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 |
| std/core | 0.0 | 0.1 | 0.1 | 0.1 | 0.1 | 0.3 |

### helix-services

Applications on helix-services and what it's built on (`libs/services/tests/sizes/`), each adding one service, with the platform's adapters it requires, to the one before, from a window cleared each frame: what a service costs is its row's increment, gzip; brotli in brackets. Each service's bytes are counted under its package; the adapters' under their interface.

| rung | adds | raw | gzip (brotli) | increment |
|---|---|---:|---:|---:|
| 1-clear | a window cleared each frame: the platform's window, its events and the GPU, without a service | 38.6 | 8.5 (7.6) |  |
| 2-time | the game's time and a timer | 42.1 | 9.3 (8.2) | +0.8 |
| 3-config | an option read | 44.5 | 10.0 (8.8) | +0.7 |
| 4-input | an action bound to a key and a gamepad button, read each frame | 67.8 | 14.5 (12.6) | +4.5 |
| 5-saves | a value loaded, set and written | 83.7 | 18.2 (15.8) | +3.7 |
| 6-assets | a file loaded from a file system | 89.2 | 19.4 (16.7) | +1.2 |
| 7-server | a server after the file system, its files downloaded and stored (RevalidateCache) | 114.2 | 24.9 (21.3) | +5.5 |
| 8-audio | a sound loaded through the assets and played | 133.2 | 28.9 (24.7) | +4.0 |
| 9-manifest | the server's copies known by its manifests (ManifestCache) | 144.2 | 31.1 (26.6) | +2.3 |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-clear | 2-time | 3-config | 4-input | 5-saves | 6-assets | 7-server | 8-audio | 9-manifest |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| services/assets | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 4.5 | 18.5 | 18.5 | 28.2 |
| haxe metadata | 8.8 | 9.1 | 9.4 | 12.8 | 14.4 | 14.9 | 17.2 | 19.2 | 19.4 |
| platform/graphics | 16.6 | 16.6 | 16.6 | 16.6 | 16.6 | 16.6 | 16.6 | 16.6 | 16.6 |
| services/input | 0.0 | 0.0 | 0.0 | 10.3 | 10.3 | 10.3 | 10.3 | 10.3 | 10.3 |
| std/js | 3.6 | 3.6 | 4.3 | 5.1 | 7.7 | 7.7 | 9.4 | 9.8 | 10.0 |
| platform/audio | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 8.3 | 8.3 |
| services/audio | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.7 | 5.7 |
| platform/http | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.5 | 5.5 | 5.5 |
| services/saves | 0.0 | 0.0 | 0.0 | 0.0 | 4.8 | 4.8 | 4.8 | 4.8 | 4.8 |
| platform/keyboard | 0.0 | 0.0 | 0.0 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 | 4.5 |
| platform/shared | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 |
| platform/filesystem | 0.0 | 0.0 | 0.0 | 0.0 | 3.0 | 3.0 | 3.2 | 3.2 | 4.0 |
| platform/events | 3.5 | 3.5 | 3.5 | 3.6 | 3.6 | 3.6 | 3.6 | 3.6 | 3.6 |
| application | 0.8 | 1.0 | 1.1 | 1.8 | 2.2 | 2.6 | 3.0 | 3.4 | 3.4 |
| platform/gamepads | 0.0 | 0.0 | 0.0 | 3.3 | 3.3 | 3.3 | 3.3 | 3.3 | 3.3 |
| services/time | 0.0 | 2.9 | 2.9 | 2.9 | 2.9 | 2.9 | 2.9 | 2.9 | 2.9 |
| platform/audiodecoder | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.3 | 2.3 |
| platform | 0.1 | 0.1 | 0.1 | 0.3 | 1.3 | 1.3 | 1.9 | 1.9 | 1.9 |
| log | 0.0 | 0.0 | 0.0 | 0.0 | 1.3 | 1.4 | 1.4 | 1.4 | 1.4 |
| std/haxe | 0.4 | 0.4 | 0.4 | 0.4 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 |
| std/core | 0.0 | 0.0 | 0.6 | 0.6 | 0.8 | 0.8 | 1.1 | 1.1 | 1.1 |
| platform/window | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 |
| services/config | 0.0 | 0.0 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 |
| platform/system | 0.0 | 0.1 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 |

### helix-render

Applications on helix-render and what it's built on (`libs/render/tests/sizes/`), each adding one feature to the one before, from the renderer's frame clearing the screen: what a feature costs is its row's increment, gzip; brotli in brackets. Its first draw introduces the batches' shader (GLSL ES contained in the application) and helix-services' shaders; its text the assets, the images and the fonts it loads a TrueType font through; its 3D the 3D batch, a mesh and an unlit material; its light the lights and the lit materials' one shader, every shading, counted under `BatchLighting`, which compiles it. helix-render's bytes are counted by source file, or by package for `effects`.

| rung | adds | raw | gzip (brotli) | increment |
|---|---|---:|---:|---:|
| 1-clear | the renderer's frame, the screen cleared each frame through it | 111.0 | 23.5 (20.4) |  |
| 2-sprites | sprites: a texture created from an image in memory, drawn turned by the 2D batch | 164.1 | 34.6 (29.5) | +11.0 |
| 3-text | text: a TrueType font loaded from beside the page, rasterized by the page's canvas, measured and drawn, and wrapped in a layout | 246.8 | 53.3 (44.7) | +18.7 |
| 4-shapes | shapes: lines, a polyline, rectangles rounded and not, circles, ellipses and polygons, filled and stroked | 261.8 | 56.5 (47.3) | +3.2 |
| 5-mesh | 3D: a cube created in memory, drawn unlit through a camera by the 3D batch, over the 2D | 378.4 | 78.9 (65.1) | +22.4 |
| 6-lit | light: the cube drawn lit, metallic-roughness, under a sun and an ambient light | 441.8 | 89.1 (73.1) | +10.2 |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-clear | 2-sprites | 3-text | 4-shapes | 5-mesh | 6-lit |
|---|---:|---:|---:|---:|---:|---:|
| services/shaders | 20.7 | 40.9 | 40.9 | 40.9 | 69.7 | 106.7 |
| platform/graphics | 51.6 | 52.3 | 52.3 | 52.3 | 52.8 | 52.8 |
| render/Batch3d | 0.0 | 0.0 | 0.0 | 0.0 | 35.0 | 35.1 |
| haxe metadata | 12.6 | 15.8 | 20.4 | 20.5 | 23.6 | 24.8 |
| math | 0.2 | 3.9 | 6.5 | 6.5 | 24.7 | 24.7 |
| render/BatchLighting | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 22.5 |
| formats | 0.0 | 0.0 | 18.6 | 18.6 | 18.6 | 18.6 |
| render/Batch2d | 0.0 | 14.0 | 14.4 | 15.9 | 18.4 | 18.4 |
| services/assets | 0.0 | 0.0 | 17.6 | 17.6 | 17.6 | 17.6 |
| render/Renderer | 5.6 | 9.5 | 9.8 | 9.8 | 11.3 | 11.3 |
| render/GpuMesh | 0.0 | 0.0 | 0.0 | 0.0 | 11.0 | 11.0 |
| std/js | 5.4 | 6.5 | 10.1 | 10.1 | 10.6 | 10.6 |
| render/PlaneDrawing2d | 0.0 | 2.7 | 5.0 | 9.0 | 9.0 | 9.0 |
| render/Tessellator2d | 0.0 | 0.0 | 0.0 | 8.7 | 8.7 | 8.7 |
| services/fonts | 0.0 | 0.0 | 6.9 | 6.9 | 6.9 | 6.9 |
| geometry | 0.0 | 0.3 | 0.3 | 0.3 | 6.4 | 6.4 |
| platform/shared | 5.9 | 5.9 | 5.9 | 5.9 | 5.9 | 5.9 |
| platform/http | 0.0 | 0.0 | 5.5 | 5.5 | 5.5 | 5.5 |
| platform/fontrasterizer | 0.0 | 0.0 | 5.1 | 5.1 | 5.1 | 5.1 |
| render/RenderFill | 0.0 | 0.0 | 0.0 | 0.0 | 4.2 | 4.2 |
| application | 0.9 | 1.2 | 2.5 | 3.2 | 3.7 | 3.9 |
| platform/events | 3.5 | 3.5 | 3.5 | 3.5 | 3.5 | 3.5 |
| platform/filesystem | 0.0 | 0.0 | 3.2 | 3.2 | 3.2 | 3.2 |
| platform | 1.3 | 1.3 | 3.0 | 3.0 | 3.0 | 3.0 |
| render/GpuFont | 0.0 | 0.0 | 2.9 | 2.9 | 2.9 | 2.9 |
| render/RenderView | 0.0 | 0.0 | 0.0 | 0.0 | 2.8 | 2.8 |
| render/TextLayout | 0.0 | 0.0 | 2.4 | 2.4 | 2.4 | 2.4 |
| std/haxe | 0.4 | 0.4 | 1.3 | 1.3 | 2.0 | 2.0 |
| log | 0.0 | 0.0 | 1.4 | 1.4 | 1.4 | 1.4 |
| std/core | 0.1 | 0.1 | 1.3 | 1.3 | 1.3 | 1.3 |
| render/Material3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.4 | 1.1 |
| render/RenderStream | 0.7 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 |
| render/RenderDraw | 0.6 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 |
| services/images | 0.0 | 0.8 | 1.0 | 1.0 | 1.0 | 1.0 |
| render/Light3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.9 |
| render/Texture2d | 0.2 | 0.7 | 0.8 | 0.8 | 0.9 | 0.9 |
| platform/window | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 | 0.7 |
| render/TextureRegion2d | 0.0 | 0.6 | 0.6 | 0.6 | 0.6 | 0.6 |
| render/RenderPass | 0.3 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 |
| render/DirectionalLight3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.5 |
| render/View3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.4 | 0.4 |
| render/Environment3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.3 |
| render/RenderTarget2d | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 |
| render/MeshState3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.2 | 0.2 |
| render/Fog3d | 0.0 | 0.0 | 0.0 | 0.0 | 0.1 | 0.1 |
| platform/imagedecoder | 0.0 | 0.0 | 0.1 | 0.1 | 0.1 | 0.1 |

### helix-raylib

Applications written in raylib on helix-raylib (`engines/raylib/tests/sizes/`), each adding one feature to the one before, from a window cleared each frame: what a feature costs through raylib's API is its row's increment, gzip; brotli in brackets. Against the services' ladder this is what the familiar API costs (DECISIONS 15): helix-raylib's window introduces its time, the screen (with the saves it stores its state in) and the keyboard, so its first rung contains them; the rest (the assets its files load through, the image decoder, the dropped files) arrives with the functions that require it (DECISIONS 30). Each rung's `@:adds` names what it adds. Its 3D starts with a cube created in memory (GenMeshCube, LoadModelFromMesh), drawn unlit with a camera: the 3D drawing alone, so the glTF rung after it is the reader's own cost. helix-raylib's bytes are counted by source file: raylib's modules (R*) and its internals, its facade and structs as raylib. The last two rungs are its high-water marks. The game is what a real game uses, one file format of each kind (a skinned, blended glTF model, PNG textures, a TTF font, WAV sounds and Ogg music, every input, a save, a shader and a render texture). The kitchen sink calls every function of `Raylib`, `Raymath`, `Rlgl`, `Raygui`, `Raylib6` and `helix.raylib.extras` that compiles, written as the application builds (its `Everything.hx`), and every reader by a constant name of each extension, so every part of helix-raylib is included: it is the comparison point for whole-library sizes, such as an Emscripten build of raylib exporting everything.

| rung | adds | raw | gzip (brotli) | increment |
|---|---|---:|---:|---:|
| 1-window | a window cleared each frame: raylib's loop and frame, and what helix-raylib builds before main | 178.9 | 37.5 (31.7) |  |
| 2-shapes | 2D shapes: a rectangle, a circle, a line and a triangle | 207.2 | 42.6 (35.7) | +5.1 |
| 3-text | text in raylib's default font | 233.2 | 49.1 (40.9) | +6.5 |
| 4-texture | a texture loaded with LoadTextureAsync and drawn | 294.5 | 62.0 (51.2) | +12.9 |
| 5-cube | 3D: a cube created with GenMeshCube and LoadModelFromMesh, drawn with a camera | 346.4 | 72.9 (59.7) | +10.9 |
| 6-model | a glTF model loaded with LoadModelAsync and drawn beside the cube | 429.1 | 90.2 (73.3) | +17.3 |
| 7-skinned | the model's animations loaded with LoadModelAnimationsAsync and one played | 474.4 | 99.1 (79.9) | +8.9 |
| 8-lit | light: the model lit by raylib's examples' lighting shader, compiled ahead of time and loaded with LoadCompiledShaderAsync, and one light from the Lighting extra's CreateLight | 504.8 | 104.8 (84.2) | +5.7 |
| 9-audio | audio: a sound loaded with LoadSoundAsync and played once it is loaded | 528.3 | 109.7 (88.2) | +4.8 |
| 10-game | a game: what a real game uses, its file formats one of each | 731.2 | 147.8 (118.5) | +38.1 |
| 11-everything | everything: every function of Raylib, Raymath, Rlgl, Raygui, Raylib6 and helix.raylib.extras an application can call, and every file reader | 2124.9 | 366.7 (278.9) | +219.0 |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-window | 2-shapes | 3-text | 4-texture | 5-cube | 6-model | 7-skinned | 8-lit | 9-audio | 10-game | 11-everything |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| services/shaders | 29.4 | 31.0 | 31.0 | 31.0 | 31.7 | 31.7 | 34.6 | 35.6 | 35.6 | 35.6 | 146.0 |
| formats | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 26.7 | 26.7 | 26.7 | 26.7 | 49.1 | 134.5 |
| raylib/RTextures | 0.0 | 0.0 | 6.2 | 8.7 | 8.7 | 8.7 | 8.7 | 8.7 | 8.7 | 12.5 | 114.6 |
| math | 8.8 | 9.5 | 9.5 | 9.5 | 23.6 | 34.1 | 41.1 | 41.1 | 41.1 | 48.2 | 106.4 |
| application | 0.6 | 1.0 | 1.1 | 1.4 | 1.8 | 2.1 | 2.5 | 2.9 | 3.2 | 8.0 | 104.5 |
| raylib/RGuiControls | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 86.7 |
| raylib/RCore | 2.3 | 2.3 | 2.3 | 2.4 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 17.5 | 85.4 |
| raylib/RModels | 0.0 | 0.0 | 0.0 | 0.0 | 7.5 | 7.9 | 8.2 | 8.5 | 8.5 | 12.8 | 81.5 |
| raylib/RShapes | 0.0 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 4.5 | 64.1 |
| raylib/Frame | 26.7 | 31.3 | 32.4 | 32.4 | 39.9 | 39.9 | 39.9 | 39.9 | 39.9 | 40.3 | 61.2 |
| platform/graphics | 54.8 | 56.1 | 56.1 | 56.1 | 56.1 | 56.1 | 56.6 | 56.6 | 56.6 | 57.6 | 61.1 |
| haxe metadata | 13.6 | 14.7 | 15.4 | 20.3 | 21.3 | 24.6 | 25.4 | 25.9 | 28.1 | 35.5 | 55.8 |
| raylib/RText | 0.0 | 0.0 | 4.9 | 4.9 | 4.9 | 4.9 | 4.9 | 4.9 | 4.9 | 17.1 | 54.0 |
| raylib/RLighting | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 46.1 |
| raylib/Animations | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.6 | 19.4 | 19.4 | 19.4 | 21.7 | 33.7 |
| raylib/Shadows | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 33.1 |
| services/input | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 15.5 | 33.1 |
| raylib/RGui | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 31.1 |
| raylib/RAudio | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.2 | 7.5 | 30.3 |
| services/images | 0.0 | 0.2 | 0.2 | 1.9 | 1.9 | 3.2 | 3.2 | 3.2 | 3.2 | 4.4 | 29.9 |
| raylib/Runtime | 9.3 | 9.8 | 9.9 | 18.7 | 18.7 | 19.0 | 19.0 | 19.0 | 19.0 | 24.4 | 28.5 |
| services/assets | 0.0 | 0.0 | 0.0 | 18.5 | 18.5 | 18.5 | 18.5 | 18.5 | 18.5 | 25.1 | 27.0 |
| platform/audio | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 8.3 | 24.5 | 26.4 |
| raylib/FrameConverter | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 24.3 | 25.2 |
| std/haxe | 0.4 | 0.4 | 0.7 | 2.0 | 2.6 | 4.3 | 4.3 | 4.3 | 4.3 | 4.4 | 24.4 |
| raylib/Models | 0.0 | 0.0 | 0.0 | 0.0 | 8.6 | 21.1 | 21.3 | 21.3 | 21.3 | 21.8 | 24.2 |
| raylib/Emitters | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 24.0 |
| geometry | 0.0 | 0.0 | 0.0 | 0.0 | 1.3 | 8.3 | 8.3 | 8.3 | 8.3 | 9.7 | 23.2 |
| raylib | 0.0 | 0.8 | 1.4 | 1.5 | 5.9 | 6.6 | 6.9 | 7.4 | 7.6 | 9.4 | 22.9 |
| raylib/SceneLights | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 21.3 | 21.3 | 21.3 | 21.6 |
| raylib/Pixels | 0.0 | 0.0 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 19.3 |
| raylib/Automation | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 18.7 |
| raylib/RDebug | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 18.2 |
| raylib/EmitterDraws | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 18.2 |
| raylib/Textures | 0.5 | 4.5 | 7.9 | 9.4 | 10.9 | 12.8 | 12.8 | 13.1 | 13.1 | 13.3 | 17.7 |
| raylib/ParShapes | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 17.4 |
| raylib/RTexturesAsync | 0.0 | 0.0 | 0.0 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 2.7 | 16.5 |
| raylib/RRlgl | 0.0 | 3.0 | 3.0 | 3.0 | 3.1 | 3.1 | 3.1 | 3.1 | 3.1 | 5.9 | 16.1 |
| raylib/GuiIcons | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 15.3 |
| raylib/RFilesAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.1 | 14.3 |
| raylib/VirtualGamepads | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 13.6 |
| raylib/Skinning | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 13.3 | 13.3 | 13.3 | 13.3 | 13.6 |
| raylib/RModelsMerged | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 13.1 |
| std/js | 6.0 | 6.0 | 6.9 | 10.6 | 10.6 | 11.2 | 11.2 | 11.3 | 11.3 | 11.9 | 12.5 |
| services/audio | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 6.2 | 10.0 | 12.0 |
| raylib/RGuiSkins | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 10.5 |
| services/models | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 10.5 | 10.5 | 10.5 | 10.5 | 10.5 | 10.5 |
| platform/shared | 6.2 | 6.5 | 6.5 | 6.9 | 6.9 | 6.9 | 6.9 | 6.9 | 6.9 | 9.5 | 10.3 |
| raylib/RWindowAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.7 | 9.0 |
| platform/window | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.9 | 8.6 |
| raylib/Program | 4.0 | 4.0 | 4.0 | 4.0 | 6.6 | 7.0 | 8.5 | 8.6 | 8.6 | 8.6 | 8.6 |
| raylib/RTextureDraws | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 8.3 |
| raylib/RModelsAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.2 | 2.4 | 2.4 | 2.4 | 2.4 | 7.9 |
| services/window | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 6.1 | 7.5 |
| raylib/RTextureAtlases | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 7.4 |
| platform/fontrasterizer | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.1 | 7.1 |
| raylib/ObjModels | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 7.1 |
| services/fonts | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.9 | 7.0 |
| raylib/RMath | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.8 | 0.8 | 0.8 | 0.8 | 1.2 | 6.8 |
| raylib/RAudioAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.8 | 1.6 | 6.6 |
| raylib/RTextureFills | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 6.1 |
| raylib/RMaterials | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.9 |
| platform/http | 0.0 | 0.0 | 0.0 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 |
| platform/mouse | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.3 | 5.3 |
| raylib/RTextAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.4 | 5.2 |
| platform/keyboard | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 4.6 | 4.7 |
| platform/filesystem | 0.0 | 0.0 | 0.0 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.9 | 4.6 |
| raylib/Waves | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 4.4 |
| platform/gamepads | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.5 | 4.4 |
| raylib/RGuiAsync | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 4.3 |
| platform/tilt | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 4.0 |
| raylib/RCompiledShaders | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.8 | 1.8 | 1.8 | 3.9 |
| raylib/MemoryFiles | 0.0 | 0.0 | 0.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 2.2 | 3.8 |
| raylib/DefaultFont | 0.0 | 0.0 | 3.8 | 3.8 | 3.8 | 3.8 | 3.8 | 3.8 | 3.8 | 3.8 | 3.8 |
| platform/events | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 |
| raylib/RDevice | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 3.6 |
| platform | 0.8 | 0.8 | 0.9 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.9 | 3.1 |
| services/time | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.8 | 2.8 |
| raylib/Surfaces | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.7 | 2.7 | 2.7 | 2.7 |
| raylib/RRenderTextureFit | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.4 |
| platform/clipboard | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.4 |
| platform/audiodecoder | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.3 | 2.4 | 2.4 |
| raylib/RParticles | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 2.3 |
| platform/system | 0.3 | 0.3 | 0.3 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 2.2 |
| std/core | 0.3 | 0.3 | 0.3 | 1.3 | 1.3 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 2.1 |
| raylib/Stereo | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.9 |
| raylib/Answers | 0.0 | 0.0 | 0.0 | 0.2 | 0.2 | 0.2 | 0.2 | 0.2 | 0.2 | 0.6 | 1.9 |
| platform/imagedecoder | 0.0 | 0.0 | 0.0 | 1.6 | 1.6 | 1.6 | 1.6 | 1.6 | 1.6 | 1.9 | 1.9 |
| raylib/RModelsPosed | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.8 |
| platform/touch | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.7 | 1.8 |
| raylib/RVirtualGamepad | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.8 |
| raylib/CallbackFiles | 0.0 | 0.0 | 0.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | 1.4 | 1.5 |
| raylib/FontAssets | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.5 | 1.5 |
| raylib/FontAtlases | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.4 |
| raylib/Sprites | 0.0 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 |
| log | 0.0 | 0.0 | 0.0 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 |
| raylib/DroppedFiles | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.3 |
| raylib/RModelsMasked | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.2 |
| services/screenshots | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.1 |
| raylib/ShadowSlots | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.0 | 1.0 | 1.0 | 1.0 |
| raylib/RSprites | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.0 |
| raylib/Mipmaps | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.9 |
| raylib/EarlyEvents | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 | 0.9 |
| platform/export | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.7 |
| raylib/RModels6 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.5 | 0.5 |
| raylib/LitProgram | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.4 |
| raylib/HostAssets | 0.0 | 0.0 | 0.0 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 | 0.4 |
| raylib/MeshGpu | 0.0 | 0.0 | 0.0 | 0.0 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 |
| raylib/RLights | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.3 | 0.3 | 0.3 | 0.3 |
| raylib/SyncLoads | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.2 |
| raylib/AudioStreams | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.2 | 0.2 |

### helix-gyre

Applications on Gyre, helix's retained engine (`engines/gyre/tests/sizes/`), each adding one feature to the one before, from a scene cleared each frame: what a feature costs is its row's increment, gzip; brotli in brackets. A rung is added with each step of the renderer (engines/gyre/RENDERER.md): its UI's rectangles bring the UI's pass, the quad batch and its shader, the images' GPU copies, and the assets and the image decoder its image loads through; its text the label, its layout and the built-in font. Gyre's bytes are counted as the engine and its renderer.

| rung | adds | raw | gzip (brotli) | increment |
|---|---|---:|---:|---:|
| 1-window | a scene cleared: the application, its loop and the renderer's frame | 73.2 | 15.9 (13.9) |  |
| 2-ui | a panel and an image loaded from a file: the UI's pass, the quad batch, the panels' nine slices, the images' GPU copies, the assets and the image decoder | 213.3 | 45.9 (39.0) | +30.0 |
| 3-text | a label in the built-in font: the label, its layout, the built-in font and the fonts' GPU copies | 231.2 | 51.0 (43.1) | +5.1 |
| 4-model | a glTF model placed in the scene: the model, its parts and materials, the walk, the models' pass (its lit and unlit programs, lit by the default sun, and its sort by key), the meshes' GPU copies and the glTF reader | 503.5 | 103.8 (84.1) | +52.8 |
| 5-skinned | skinning: the model's own animation played on its base layer, the model posed by its skeleton and drawn by its bones through the bone palette and the skinned programs, under the default sun | 593.7 | 120.6 (96.6) | +16.8 |
| 6-lit | light: a directional, a point, a spot and a hemisphere light over the model, the lights' collection and their table, listed by the cells of the view | 632.0 | 127.2 (101.7) | +6.6 |
| 7-shadows | shadows: the directional, the spot and the point light cast shadows, the shadows' passes before the screen's drawing the model's parts into the layers of one shadow map through the casters' programs, and the lit programs' shadowed twins reading it | 907.9 | 160.0 (114.4) | +32.8 |
| 8-particles | particles: an emitter of sparks over the model, its births on the CPU and its particles drawn from their records by one instanced draw with the blended surfaces | 951.9 | 172.7 (121.2) | +12.7 |
| 9-2d-sprites | adds to 2-ui: a 2D layer of three sprites under 2-ui's panel and image, the 2D nodes, their camera at the window's top left, the 2D walk and the sprites' quads, without the 3D tree | 248.9 | 53.0 (44.8) | +-119.7 |
| 10-2d-sprite-batch | a sprite batch of a hundred quads in the 2D layer: the batch's node, its arrays, its records and copies on the GPU, and the batches' program | 272.6 | 57.0 (48.1) | +4.0 |
| 11-2d-animated-sprites | an animated sprite playing a clip of a sheet of equal cells created in code: the sheet, the sprite, the clips' advance after the steps, without a JSON reader | 288.7 | 60.8 (50.7) | +3.8 |
| 12-2d-aseprite-sheet | an animated sprite of a sheet read from Aseprite's JSON: the reader and the JSON's parser | 302.9 | 64.3 (53.5) | +3.5 |
| 13-2d-rectangle | a rectangle filled and one outlined in the 2D layer: the shapes' corners through the node's world and the camera, the quad batch's white texture | 308.9 | 65.1 (54.1) | +0.8 |
| 14-2d-circle | a circle filled and one outlined in the 2D layer: its segments read from its radius as drawn | 311.7 | 65.7 (54.6) | +0.6 |
| 15-2d-line | a line through points in the 2D layer: its segments, their mitred and bevelled joints | 321.2 | 67.4 (56.0) | +1.8 |
| 16-2d-polygon | a concave polygon filled and one outlined in the 2D layer: its points divided into triangles | 327.2 | 68.7 (56.9) | +1.2 |
| 17-2d-text | a text in the built-in font in the 2D layer, turned: its layout and its glyphs through the node's world and the camera | 348.6 | 74.1 (61.2) | +5.4 |
| 18-2d-pick | picking each frame at the window's middle in the 2D layer: each kind's hit test | 360.6 | 76.3 (62.5) | +2.2 |
| 19-2d-particles | a 2D emitter of sparks: its births on the CPU and its particles written into the quad batch each frame as soft round dots | 377.0 | 80.2 (65.4) | +3.9 |
| 20-2d-tile-map | a map created in Tiled: its reader, its loader and its layers' nodes, the cells in view written into the quad batch each frame | 482.7 | 101.5 (81.8) | +21.3 |
| 21-3d-pick | picking each frame at the window's middle in 5-skinned's 3D layer: the model's triangles in its pose | 614.1 | 125.2 (99.8) | +23.7 |
| 22-2d-collision | adds to 20-2d-tile-map: bodies and colliders, moved in the fixed steps | 565.5 | 115.2 (93.2) | +-10.0 |
| 23-2d-solid-tiles | the map's tiles solid, and a ray cast | 584.2 | 119.1 (96.0) | +3.8 |
| 24-3d-collision | adds to 4-model: 3D bodies and colliders, moved in the fixed steps | 633.0 | 124.6 (100.7) | +5.5 |
| 25-3d-bone-colliders | a model posed in the fixed steps, its bones followed by colliders, which push a body | 732.0 | 143.3 (114.2) | +18.8 |
| 26-3d-mesh-colliders | a model whose parts are colliders of their triangles | 765.6 | 149.0 (118.5) | +5.7 |
| 27-3d-light-volume | a point light baked into a light volume that a model is in | 1111.0 | 202.3 (143.5) | +53.3 |
| 28-ui-model | a model in the UI | 1133.3 | 206.4 (146.4) | +4.1 |
| 29-scene-shaders | the scene's shaders compiled before they are drawn with | 1145.2 | 208.7 (148.1) | +2.3 |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-window | 2-ui | 3-text | 4-model | 5-skinned | 6-lit | 7-shadows | 8-particles | 9-2d-sprites | 10-2d-sprite-batch | 11-2d-animated-sprites | 12-2d-aseprite-sheet | 13-2d-rectangle | 14-2d-circle | 15-2d-line | 16-2d-polygon | 17-2d-text | 18-2d-pick | 19-2d-particles | 20-2d-tile-map | 21-3d-pick | 22-2d-collision | 23-2d-solid-tiles | 24-3d-collision | 25-3d-bone-colliders | 26-3d-mesh-colliders | 27-3d-light-volume | 28-ui-model | 29-scene-shaders |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| gyre/renderer | 2.4 | 19.5 | 32.3 | 100.6 | 127.4 | 161.7 | 246.9 | 275.7 | 34.7 | 53.3 | 53.3 | 53.3 | 57.0 | 57.4 | 65.3 | 65.3 | 76.7 | 84.4 | 94.2 | 102.6 | 141.9 | 102.6 | 102.6 | 100.6 | 127.4 | 127.4 | 267.6 | 277.9 | 288.0 |
| services/shaders | 0.0 | 15.2 | 15.2 | 50.8 | 59.1 | 59.1 | 236.3 | 241.3 | 15.2 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 17.0 | 59.1 | 17.0 | 17.0 | 50.8 | 59.1 | 59.1 | 244.3 | 245.1 | 245.1 |
| gyre/collision | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 75.0 | 92.5 | 115.5 | 121.4 | 147.0 | 147.0 | 147.0 | 147.0 |
| gyre | 20.4 | 35.8 | 38.4 | 68.4 | 112.9 | 114.0 | 114.4 | 116.8 | 43.2 | 45.1 | 60.2 | 71.8 | 73.6 | 75.6 | 76.8 | 82.3 | 89.9 | 94.0 | 95.9 | 128.3 | 113.4 | 132.0 | 132.6 | 75.1 | 124.7 | 131.9 | 136.8 | 142.7 | 143.5 |
| platform/graphics | 16.8 | 48.9 | 48.9 | 50.2 | 52.0 | 52.0 | 53.1 | 53.1 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 48.9 | 52.0 | 48.9 | 48.9 | 50.2 | 52.0 | 52.0 | 52.0 | 54.6 | 55.2 |
| formats | 0.0 | 0.0 | 0.0 | 47.2 | 47.2 | 47.2 | 47.2 | 47.2 | 0.0 | 0.0 | 0.0 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 33.3 | 47.2 | 33.3 | 33.5 | 47.2 | 47.2 | 47.2 | 47.2 | 47.2 | 47.2 |
| haxe metadata | 11.1 | 20.3 | 21.2 | 30.4 | 33.0 | 34.0 | 40.5 | 42.9 | 21.9 | 22.9 | 23.7 | 24.1 | 24.3 | 24.5 | 24.7 | 24.9 | 25.5 | 25.6 | 26.7 | 33.3 | 33.2 | 35.2 | 35.6 | 33.0 | 35.5 | 36.1 | 44.7 | 45.8 | 46.1 |
| math | 0.0 | 0.0 | 0.0 | 25.8 | 31.2 | 32.7 | 34.9 | 39.8 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 10.2 | 13.2 | 13.2 | 32.8 | 14.8 | 14.8 | 29.9 | 32.7 | 32.7 | 38.4 | 39.9 | 39.9 |
| geometry | 0.0 | 0.0 | 0.0 | 24.1 | 24.8 | 24.8 | 28.0 | 28.4 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.5 | 0.5 | 28.3 | 0.5 | 0.5 | 24.1 | 25.0 | 25.0 | 25.4 | 25.4 | 25.4 |
| std/haxe | 0.4 | 1.3 | 1.3 | 5.0 | 5.0 | 5.0 | 5.0 | 5.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 2.0 | 21.5 | 5.0 | 21.5 | 21.5 | 5.0 | 5.0 | 5.0 | 5.1 | 5.1 | 5.1 |
| services/models | 0.0 | 0.0 | 0.0 | 19.0 | 19.0 | 19.0 | 19.0 | 19.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 19.0 | 0.0 | 0.0 | 19.0 | 19.0 | 19.0 | 19.0 | 19.0 | 19.0 |
| services/assets | 0.0 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.6 | 18.6 | 18.6 | 18.6 | 18.6 | 18.6 | 18.6 | 18.6 | 18.6 | 18.3 | 18.6 | 18.6 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 | 18.3 |
| std/js | 4.9 | 9.8 | 9.8 | 11.7 | 11.7 | 11.7 | 11.7 | 11.7 | 9.8 | 9.8 | 9.8 | 10.1 | 10.1 | 10.1 | 10.1 | 10.1 | 10.1 | 10.1 | 10.1 | 11.0 | 11.7 | 11.0 | 11.0 | 11.7 | 11.7 | 11.7 | 11.8 | 11.8 | 11.8 |
| services/images | 0.0 | 2.7 | 2.7 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 2.7 | 8.6 | 2.7 | 2.7 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 | 8.6 |
| platform/shared | 4.1 | 6.7 | 6.7 | 6.9 | 6.9 | 6.9 | 6.9 | 6.9 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.8 | 6.9 | 6.8 | 6.8 | 6.9 | 6.9 | 6.9 | 6.9 | 6.9 | 6.9 |
| services/tilemaps | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 5.7 | 0.0 | 5.7 | 5.7 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 |
| services/window | 0.0 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 | 5.7 |
| platform/http | 0.0 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 | 5.5 |
| application | 0.2 | 0.5 | 0.6 | 0.9 | 0.9 | 1.3 | 1.4 | 1.6 | 1.0 | 1.5 | 1.7 | 2.0 | 2.2 | 2.4 | 2.6 | 3.0 | 3.1 | 3.3 | 3.4 | 3.6 | 1.1 | 4.2 | 4.4 | 1.5 | 1.7 | 1.9 | 2.2 | 2.3 | 2.3 |
| tweens | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 | 4.1 |
| platform/events | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 | 3.7 |
| platform/filesystem | 0.0 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 | 3.2 |
| services/time | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 | 2.6 |
| platform | 0.1 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 | 2.5 |
| platform/window | 0.9 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 | 2.1 |
| platform/imagedecoder | 0.0 | 1.8 | 1.8 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.8 | 1.9 | 1.8 | 1.8 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 | 1.9 |
| services/fonts | 0.0 | 0.0 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 0.0 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 |
| log | 1.3 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 |
| std/core | 0.0 | 1.3 | 1.3 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.3 | 1.4 | 1.3 | 1.3 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 | 1.4 |
| platform/system | 0.2 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 | 0.3 |

### helix-jolt

Applications on helix-jolt alone (`libs/jolt/tests/sizes/`), each adding one feature of JoltPhysics.js's API to the one before, from a world stepped: what a feature costs is its row's increment, gzip; brotli in brackets. A page fetches `jolt.wasm` beside the JavaScript, the whole of Jolt and the same module for every rung, so a feature costs JavaScript alone; the last column is a page's whole download. Its first rung includes what every step and `Jolt.destroy` reach: the constraints' motors, written before each step, and the shapes and constraints forgotten with the world. helix-jolt's bytes are counted as its API and its internals.

`jolt.wasm`, KB: 869.9 raw, 260.8 gzip (194.3 brotli).

| rung | adds | raw | gzip (brotli) | increment | with jolt.wasm, gzip (brotli) |
|---|---|---:|---:|---:|---:|
| 1-world | a world stepped: its layers, its settings and the step | 18.0 | 3.9 (3.5) |  | 264.7 (197.8) |
| 2-bodies | a box falling onto a floor and its position read | 45.9 | 5.7 (5.0) | +1.8 | 266.5 (199.3) |
| 3-shapes | a sphere, a capsule, a convex hull and a mesh | 57.3 | 7.9 (6.9) | +2.2 | 268.7 (201.2) |
| 4-queries | a ray cast and a shape collided with the world | 73.7 | 9.9 (8.5) | +2.0 | 270.7 (202.9) |
| 5-contacts | a sensor and the contact events of each step | 77.4 | 10.5 (9.0) | +0.6 | 271.3 (203.4) |
| 6-constraints | a door hinged to the world, turned by its motor | 97.9 | 11.7 (9.9) | +1.2 | 272.5 (204.2) |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-world | 2-bodies | 3-shapes | 4-queries | 5-contacts | 6-constraints |
|---|---:|---:|---:|---:|---:|---:|
| jolt | 11.7 | 28.6 | 33.8 | 46.8 | 49.6 | 68.6 |
| jolt/internal | 0.0 | 8.9 | 9.6 | 9.6 | 9.6 | 9.6 |
| haxe metadata | 2.6 | 3.6 | 5.9 | 7.5 | 7.7 | 8.7 |
| application | 0.9 | 1.4 | 2.6 | 3.4 | 4.0 | 4.6 |
| std/js | 2.4 | 2.4 | 4.4 | 4.4 | 4.4 | 4.4 |
| math | 0.0 | 0.6 | 0.6 | 1.2 | 1.2 | 1.2 |
| std/haxe | 0.4 | 0.4 | 0.4 | 0.9 | 0.9 | 0.9 |

### helix-box2d

Applications on helix-box2d alone (`libs/box2d/tests/sizes/`), each adding one feature of Box2D's API to the one before, from a world stepped: what a feature costs is its row's increment, gzip; brotli in brackets. A page fetches `box2d.wasm` beside the JavaScript, the whole of Box2D and the same module for every rung, so a feature costs JavaScript alone; the last column is a page's whole download. Its first rung includes every callback's dispatch, as the module imports them all. helix-box2d's bytes are counted as its API and its internals.

`box2d.wasm`, KB: 313.2 raw, 119.4 gzip (98.4 brotli).

| rung | adds | raw | gzip (brotli) | increment | with box2d.wasm, gzip (brotli) |
|---|---|---:|---:|---:|---:|
| 1-world | a world stepped | 59.1 | 8.1 (7.2) |  | 127.5 (105.6) |
| 2-bodies | a box falling onto the ground and its position read | 100.5 | 10.7 (9.2) | +2.7 | 130.2 (107.5) |
| 3-shapes | a circle, a capsule and a chain | 113.1 | 11.5 (9.8) | +0.8 | 130.9 (108.2) |
| 4-joints | a door on a revolute joint turned by its motor, and a wheel on a wheel joint | 131.4 | 12.7 (10.6) | +1.2 | 132.1 (109.0) |
| 5-queries | the closest hit of a ray and the shapes overlapping a box | 138.7 | 13.4 (11.3) | +0.7 | 132.8 (109.7) |
| 6-events | the contact and sensor events of each step | 149.5 | 14.4 (12.0) | +1.0 | 133.8 (110.4) |
| 7-mover | a character mover cast, collided, solved and clipped | 156.3 | 15.0 (12.5) | +0.7 | 134.5 (110.9) |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-world | 2-bodies | 3-shapes | 4-joints | 5-queries | 6-events | 7-mover |
|---|---:|---:|---:|---:|---:|---:|---:|
| box2d/internal | 43.9 | 78.9 | 87.3 | 101.0 | 104.8 | 112.4 | 115.1 |
| box2d | 5.6 | 10.2 | 13.4 | 16.5 | 18.7 | 20.9 | 23.8 |
| application | 0.3 | 1.0 | 1.8 | 3.2 | 3.9 | 4.6 | 5.7 |
| std/js | 4.8 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 | 5.6 |
| haxe metadata | 3.5 | 3.7 | 3.8 | 3.9 | 4.1 | 4.4 | 4.5 |
| std/haxe | 0.5 | 0.5 | 0.5 | 0.5 | 1.0 | 1.0 | 1.0 |
| std/core | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 |
| math | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 | 0.1 |

### helix-recast

An application on helix-recast alone (`libs/recast/tests/sizes/`): a mesh built from triangles and a path found, the whole library; gzip, brotli in brackets. A page fetches `recast.wasm` beside the JavaScript, and the last column is a page's whole download.

`recast.wasm`, KB: 86.8 raw, 40.7 gzip (35.8 brotli).

| rung | adds | raw | gzip (brotli) | increment | with recast.wasm, gzip (brotli) |
|---|---|---:|---:|---:|---:|
| 1-path | the whole library: a mesh built and a path found | 19.3 | 5.4 (4.8) |  | 46.1 (40.6) |

Each rung's JavaScript by package, raw KB, from its source map, a line's start (its indentation, a declaration's name) counted with the code it leads; "haxe metadata" is what the map doesn't attribute to a source: Haxe's per-class and per-enum metadata (names, links, constructor tables), which grows with the classes a build links.

| package | 1-path |
|---|---:|
| math | 8.7 |
| recast | 5.0 |
| std/js | 2.2 |
| haxe metadata | 1.5 |
| std/haxe | 1.1 |
| application | 0.4 |
| recast/internal | 0.4 |
<!-- /gen_sizes -->
