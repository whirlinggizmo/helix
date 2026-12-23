# Contributing

How work on this repository proceeds: what to install, how to check a change, and the tools. The rules for the code itself are in
[docs/CONVENTIONS.md](docs/CONVENTIONS.md). The agents' entry point is [AGENTS.md](AGENTS.md).

## Prerequisites

To use the libraries:

- **Haxe 4.3.7.** Enough for the browser, and for writing shaders. The platform's shader compiler fetches glslang and SPIRV-Cross into
  the user's cache the first time.
- **Natively:** hxcpp 4.3.2 (`dependencies.json`'s pin), the C/C++ compiler it drives, and SDL3. `tools/sdl3.py` locates the pinned
  release or produces it in `build/deps` for this repository. An application elsewhere names the library with `HELIX_SDL3_LIBRARY`.
  - **Linux:** GCC or clang. SDL loads X11/Xrandr/Xi/Xcursor and GL for the window and graphics, and ALSA or PulseAudio for audio.
    `tools/sdl3.py` uses the system's SDL3, or builds the pinned release with CMake.
  - **Windows:** Visual Studio's C++ build tools (MSVC). `tools/sdl3.py` unpacks the official release, and its DLL is placed beside each
    application.
  - **macOS:** Xcode's command line tools. `tools/sdl3.py` copies the official release's framework, which is placed beside each
    application.

To develop them, also:

- **Python 3** for the checks and tools in `tools/`, standard library only.
- **Node** with Playwright (Chromium) for the browser checks. The tools install it into `build/tools`.
- **CMake** for the platform's native C tests (`libs/platform/tests/native/CMakeLists.txt`, built by `helix.py test --native` with the
  compiler hxcpp uses), and on Linux to build SDL3 when the system doesn't have one.

The repository maintains its own haxelib in `build/haxelib`: a dev link to each library, the pinned hxcpp, the formatter and dox. The
tools create it as they run (`tools/pins.py`). A worktree receives a real copy of `build/haxelib`, whose dev links then point into the
worktree.

## Layout

```
libs/<library>/    the libraries (math, log, geometry, tweens, formats, platform, services, render): haxelib.json, README.md, src/, tests/ (and examples/, vendor/)
engines/<engine>/  the engines over them (raylib, gyre), laid out as a library is (and parity/)
tools/             the repository's checks and helpers, never shipped
docs/              the plan, the specs, conventions, architecture, the API reference and the benchmarks
build/             scratch: the repository's haxelib, SDL3, hxcpp's output (ignored)
```

## Checks

Fast ones with each step, the full ones at a milestone. Each library and each engine is tested as its own thing: a change tests the
libraries it touched and every library above that depends on one of them, read from `tools/check_layers.py`'s `LAYERS`. A change in
libs/services tests services, render and helix-raylib, and one in libs/math everything built on math. helix-raylib is tested only when it,
or a library it's built on, changed.

- `python3 helix.py test` selects the libraries from the files changed against main (the merge base of HEAD and main, and the working
  tree's uncommitted and new files), and prints the selection and the files and dependencies that selected it. A file that isn't any
  library's (`helix.py`, `tools/`, `dependencies.json`, `hxformat.json`, the CI workflows) selects every library, as the tools serve them
  all. So does `docs/sizes.json`, the size ladders' baseline. Other files under `docs/` and Markdown files don't select any, but a
  library's API pages (its `api/`) select it. `helix.py test <library>...` tests those named (`helix-services`, or its directory's name,
  `services`) and their dependents, `--all` every library, as CI runs it, and `--dry-run` prints the selection and the tools' checks
  without running anything.
- Four of the tools' checks span every library and run every time: `check_layers`, `check_names`, `check_tools` and `check_docs`. The
  others follow the selection. `gen_apidoc --check --library <library>...` checks the selected libraries' `api/` and `llms.txt`, and
  `gen_sizes --check --library <library>...` their size ladders. `check_adapters` follows helix-platform, and `gen_raylib`, `gen_jolt`,
  `gen_box2d` and `gen_recast` with `--check` follow their library. With `--all` the two check every library, without `--library`. Trig's bits and the vectors'
  allocation follow helix-math, the shader compiler's tests and the platform's native C tests (the audio and events tests) follow
  helix-platform, the manifest's tests and, with `--native`, the font baker's follow helix-services, helix-jolt's, helix-box2d's, helix-recast's and helix-raylib's own tests follow their
  library, and so do the applications each engine refuses to build (`engines/<engine>/tests/refused`).
- The tools that execute a library's examples follow the same rule, by library: `tools/test_platform.py` for helix-platform,
  `tools/test_services.py` for helix-services (and `--library gyre` for Gyre), `tools/test_render.py` for helix-render, and `tools/test_raylib_parity.py` and
  `tools/test_raylib_pages.py` for helix-raylib, each run when its library or one it's built on changed.

When each executes:

- After an API change: `python3 tools/check_types.py --no-output`, every entry point of every library on its targets, without compiling C++.
- Before a commit: `python3 helix.py test`, `python3 tools/format_source.py --check`, `python3 tools/check_docs.py`. A commit touching doc
  comments also runs `python3 tools/gen_apidoc.py` first, since the committed reference must match them.
- A change touching helix-raylib's `Runtime`, `Frame` or what the native adapters are built over also receives one native parity suite,
  `python3 tools/test_raylib_parity.py shapes2d`. The unit suite and a page run don't open a native window, so a native-only fault passes
  them.
- At the end of a feature: the native builds (`python3 helix.py test --native`), and of `tools/test_platform.py`,
  `tools/test_services.py`, `tools/test_render.py` and `tools/test_raylib_parity.py` those the rule selects.

```console
python3 helix.py test                       # the tools' checks, the size ladders, and the tests of the libraries the change can affect
python3 helix.py test --native              # also those libraries' tests in hxcpp and, for the platform, its native C tests
python3 helix.py test services              # helix-services and every library depending on it (render, helix-raylib)
python3 helix.py test --all --dry-run       # every library (as CI runs it); --dry-run prints the selection alone
python3 tools/check_types.py --no-output    # type-check every entry point of every library on its targets
python3 tools/test_platform.py --browser <chromium>   # the platform's examples and GPU tests, natively on a private display and in Chromium
python3 tools/test_services.py --browser <chromium>   # the services' examples, natively on a private display and in Chromium
python3 tools/test_render.py --browser <chromium>     # helix-render's examples and pixel tests, on GL, SDL_GPU and WebGL2
python3 tools/test_raylib_parity.py                 # helix-raylib against raylib's own C, each suite against its release (Linux)
python3 tools/format_source.py --check             # layout
python3 tools/check_docs.py                 # doc comments
python3 tools/gen_apidoc.py                 # regenerate each library's api/ after a doc comment changes (--check in the tests)
python3 tools/gen_jolt.py                   # regenerate helix-jolt's files.xml and jolt.wasm after its C++ changes (dependencies.json's Emscripten; --check in the tests)
python3 tools/gen_box2d.py                  # regenerate helix-box2d's calls, files.xml and box2d.wasm (dependencies.json's Emscripten; --check in the tests)
python3 tools/gen_recast.py                 # regenerate helix-recast's files.xml and recast.wasm after its C++ changes (dependencies.json's Emscripten; --check in the tests)
python3 tools/gen_raylib.py                 # regenerate helix-raylib's Raylib.hx, Raymath.hx, Rlgl.hx and extras/*.hx after a section changes (--check in the tests)
```

A check reports what ran, on which target. Only what is measured is called faster or smaller (`tools/gen_sizes.py`,
`tools/gen_speed.py`).

## Windows, sound and the machine

- A check runs headless by default: a native application on a private display (`tools/private_display.py`), a page in headless Chromium,
  never on the desktop, as a new window takes the keyboard focus. Every tool that executes applications takes the same options:
  `--native` or `--page` for one kind (both by default), and `--headed` for the real display, for timing or watching (`--headless`, the
  default, specifies it).
- `SDL_AUDIO_DRIVER=dummy` silences native checks. The browser checks start Chromium with `--mute-audio`.
- A native application that may open a URL executes without `DBUS_SESSION_BUS_ADDRESS`, or it opens the desktop's browser.
- Each checkout's builds take its own `build/.lock`. A tool that takes the lock itself (`tools/gen_speed.py`) is never run under
  it.
- A timing run requires a quiet machine, without other builds and with a load average under 2, and the reference contender in the
  same run as the control. A run whose control moved is discarded.

## Builds

An example builds from the hxml files beside it, each into a directory of its own:

- `build-web.hxml` builds a page, `web/app.js`, which draws with WebGL2.
- `build-native.hxml` builds `native/Main`, which draws with GL through sokol_gfx.
- `build-native-gpu.hxml` builds `native-gpu/Main`, which draws with SDL_GPU. SDL selects SDL_GPU's graphics API (Vulkan, Direct3D 12
  or Metal) as the application starts. Not every example has this file.

An application draws with SDL_GPU by constructing `Sdl3GpuGraphicsAdapter`. The platform's examples construct it under `-D sdl_gpu`, and
helix-raylib does the same for an application built with that define.

## Tools

- **A tool reads Haxe as the compiler describes it,** `haxe -xml` or a macro run in the compile, never by matching its text. The
  compiler resolves types, parameters, metadata and doc comments as the code means them, where a pattern breaks on the next arrow or
  generic it didn't foresee. `tools/gen_raylib.py` reads helix-raylib's sections so, with a macro (`tools/haxe/Fields.hx`) for the macro
  functions `-xml` omits. A tool still matching text is changed when it is next touched.
- **Shaders are read the same way.** What a stage declares (its blocks, uniforms, attributes, textures) originates from the shader
  compiler's reflection, and its includes from the compiler's include mechanism, never from matching the GLSL's text. A library naming
  its own blocks for every shader shares them where the compiled shader declares them (`ShaderSharedBlock.whereDeclared`).
- **Tools are named for what they are:** a runnable tool is verb_noun, words apart by underscores (`check_types.py`, `gen_sizes.py`). A
  `check_` tool reads source, docs or the compiler's output and reports, without running any application it builds; a `test_` tool builds
  applications and executes them, and passes or fails on what they performed; both exit non-zero on a failure. A `gen_` tool generates
  files (committed ones), and the rest perform what their names state. The verbs are `check`, `test`, `gen`, `build`, `format`,
  `capture`, `watch` and `run`, and `tools/check_tools.py` refuses another in `tools/`. Every tool responds to `--help` with its usage
  from its docstring (a Node tool's leading comment), doesn't perform anything else then, and refuses an argument it doesn't take
  (`tools/cli.py`). A module the tools import reports that when it is executed, and is named for what it contains, a plain noun that
  can't read as a verb (`sdl3.py`, `pins.py`). Front doors retain their noun (`helix.py`). This table names every tool, and
  `tools/check_tools.py` checks all of it.
- **A tool that executes applications takes the same two choices** (`cli.runs`): what executes, `--native` or `--page` (each alone, both
  by default), and where, `--headless` (the default: a private display, headless Chromium) or `--headed` (this machine's display), so CI
  and unattended runs don't require either. A Node tool opening a page takes `--headed` and `--headless`. `test_raylib_parity.py` is the
  exception: its runs are compared against raylib's C off screen. A headed run prevents the screen from turning off while it executes
  (`tools/screen_power.py`): on Linux X's blanking and power management off, XFCE's power manager in presentation mode and GNOME's idle
  delay 0, each restored after it; on Windows the process's request that the display remain on; on macOS caffeinate. A locked session
  refuses it, as a blanked monitor doesn't have a vertical blank to pace frames by and a browser throttles a page it can't display.
- **What an application executes is Haxe,** on a library's class path under `helix.<library>.tools`
  (`helix.platform.tools.ShaderCompiler`), executed in the compiler or its interpreter, so an application doesn't require Python, and the
  tools' code is never compiled into an application. A tool requiring native code builds a native application of its own with hxcpp
  from its macro and executes it (`helix.services.tools.FontBaker`, over the platform's stb_truetype adapter). A library's examples build
  from hxml files beside them. Python and Node are the repository's own checks, never in a user's path.
- **A tool isn't a shell script.** Every tool is executed on Windows, macOS and Linux alike, so a tool is Haxe or Python, never a
  `.sh`, `.cmd` or `.bat` file. A path is joined with `haxe.io.Path.join` or `pathlib`, never with a `/` written in a string. An
  executable is started with a list of arguments, never through a shell.

| Tool | What it does |
|---|---|
| `helix.py` | The front door: `test [library...] [--all] [--dry-run] [--native] [--audio-device]` executes the tools' checks, and for the libraries the change against main can affect (or those named and their dependents, or `--all`) their tests on the interpreter and Node, the shader compiler's tests, Trig's bits across targets, and with `--native` their tests in hxcpp, the platform's native C tests and the font baker (helix-services' `FontBakerTests`) |
| `tools/check_adapters.py` | The adapter rule (docs/ARCHITECTURE.md) on `libs/platform/src/helix/platform` and its adapters |
| `tools/check_docs.py` | Every public type and member has a doc comment; only DECISIONS.md and AGENTS.md name the earlier frameworks |
| `tools/check_layers.py` | Each library names only itself and what it's built on, and a library never reaches an engine; the platform's interfaces don't name each other |
| `tools/check_names.py` | 2D and 3D named apart, counts and indices named as such (docs/CONVENTIONS.md) |
| `tools/check_tools.py` | Every tool responds to `--help`, refuses an argument it doesn't take, and is in this table |
| `tools/check_types.py` | Every entry point type-checked on its targets (`--web`: the browser alone) |
| `tools/cli.py` | The Python tools' argument parsing (a module) |
| `tools/cli.cjs` | The Node tools' argument parsing (a module) |
| `tools/format_source.py` | haxe-formatter over the libraries (`--check` only checks) |
| `tools/gen_apidoc.py` | The API reference from the doc comments: each library's `api/` (committed, a page for each type) and `build/api` (`--check`, and `--library` for some libraries alone), with each library's `llms.txt` compared with it and Gyre's `llms-full.txt` |
| `tools/build_pages.py` | The GitHub Pages site in `build/site`: the API reference's HTML at `api/`. The pages workflow deploys it |
| `tools/gen_jolt.py` | helix-jolt's files generated from Jolt Physics: its vendored sources from the pinned release (`--vendor`), hxcpp's list of them (`vendor/jolt/files.xml`), and `wasm/jolt.wasm` built by Emscripten (`--check`: the sources and the list are current) |
| `tools/gen_box2d.py` | helix-box2d's files generated from Box2D: its vendored sources from the pinned release (`--vendor`), hxcpp's list of them (`vendor/box2d/files.xml`), the calls between Haxe and Box2D generated from Box2D's `api/box2d_api.json` (`internal/hb.c`, `hb.h`, `Hb.hx`, `Calls.hx`, `Init.hx`, `Dispatch.hx`), and `wasm/box2d.wasm` built by Emscripten (`--check`: the sources, the list and the calls are current) |
| `tools/gen_recast.py` | helix-recast's files generated from Recast and Detour: their vendored sources from the pinned release (`--vendor`), hxcpp's list of them (`vendor/recast/files.xml`), and `wasm/recast.wasm` built by Emscripten (`--check`: the sources and the list are current) |
| `tools/gen_sizes.py` | Each library's and engine's web size ladder (`<directory>/tests/sizes`) against `docs/sizes.json` (`--write` regenerates it and `docs/benchmarks.md`'s web sizes, `--check`), and with `--check` what each rung links against what its `@:adds` declares (`--library` for some libraries' ladders alone) |
| `tools/gen_speed.py` | helix-raylib's speed and size against raylib C, Godot, three.js (in a page and in Electron), Lime and helix-legacy on the same applications (`tools/speed/contenders`), when requested, never in CI: the contenders whose rows are stale, or `--all`; `--write` regenerates `docs/speed.json`, `docs/benchmarks.md`'s speed tables and its charts, once the machine is quiet and the control steady |
| `tools/run_crowd.py` | Gyre's action RPG crowd (`tools/speed/contenders/gyre/crowd`): monsters walking over a mesh level, each a body and a skinned robot, at the counts given; each run's frame time and `Application.performance`'s split of it, when requested, never in CI |
| `tools/gen_raylib.py` | helix-raylib's `Raylib.hx`, `Raymath.hx`, `Rlgl.hx` and the `extras` modules: forwards to each function of its sections (`engines/raylib/src/helix/raylib/modules`, read through `haxe -xml`), by section (`--check`) |
| `tools/speed/run_page.cjs` | One page run in Chromium on the GPU (headless, or `--headed`), or in Electron (`--electron`), ANGLE over Vulkan or GL, printing the application's JSON line and the files fetched (executed by `gen_speed.py`) |
| `tools/watch_job.py` | A background job's status every ten minutes, with the Eastern time, and a line when it ends, stalls or runs past its deadline (`--exit-on-trouble` exits then) |
| `tools/screen_power.py` | Prevents the screen from turning off while a headed run uses it, on Linux, Windows and macOS, its settings restored after (a module) |
| `tools/native_build.py` | hxcpp's environment for the adapters' C, and the platform's C-only tests built with CMake (a module) |
| `tools/capture_page.cjs` | A page in Chromium (headless, or `--headed`): its errors, its result and a screenshot (executed by `test_platform.py` and `test_raylib_pages.py`) |
| `tools/pins.py` | The repository's haxelib: dev links to the libraries and the pinned hxcpp (a module) |
| `tools/test_platform.py` | The platform's examples and graphics tests on the GPU, natively on a private display and in Chromium |
| `tools/test_raylib_pages.py` | helix-raylib's page tests (`engines/raylib/tests/page`) in Chromium, headless by default, each its result and its screenshot's points |
| `tools/test_render.py` | helix-render's examples and pixel tests on the GPU, natively (GL and SDL_GPU) on a private display and in Chromium (WebGL2) |
| `tools/test_services.py` | The services' examples on the platform's real adapters, natively on a private display and in Chromium (`--library raylib` or `gyre` for helix-raylib's or Gyre's) |
| `tools/private_display.py` | A private X display for native windows in checks (a module) |
| `tools/test_raylib_parity.py` | helix-raylib against raylib's own C (`engines/raylib/parity`): each suite's C reference built against its raylib release (fetched, pinned by sha256, built into `build/raylib`), executed on a private display beside helix-raylib's |
| `tools/test_windows.py` | This checkout built and checked on a Windows machine over ssh |
| `tools/sdl3.py` | The SDL3 library a native build links: the system's, or the pinned release built into `build/deps` (a module; executed, it reports which) |
