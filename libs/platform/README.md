# helix-platform

Provides access to hardware and OS functions via adapters and interfaces. Each device is an interface in `helix.platform`, and each API
behind it is an adapter in `helix.platform.adapters.<interface>.<api>`. Note that platform doesn't have a policy of its own.

| Interface | Device | Polled | Browser Adapters | Native Adapters |
|---|---|---|---|---|
| `IGraphics` | The GPU | | `graphics.webgl2.WebGl2GraphicsAdapter` | `graphics.sokol.SokolGraphicsAdapter` (GL 4.1), `graphics.sdl3gpu.Sdl3GpuGraphicsAdapter` (Vulkan, Direct3D 12, Metal) |
| `IWindow` | The window | | `window.dom.DomWindowAdapter` | `window.sdl3.Sdl3WindowAdapter` |
| `IEvents` | The window's events, and the stream the devices add to | Yes | `events.dom.DomEventsAdapter` | `events.sdl3.Sdl3EventsAdapter` |
| `IKeyboard` | Keys and typed text | | `keyboard.dom.DomKeyboardAdapter` | `keyboard.sdl3.Sdl3KeyboardAdapter` |
| `IMouse` | The mouse | | `mouse.dom.DomMouseAdapter` | `mouse.sdl3.Sdl3MouseAdapter` |
| `ITouch` | Fingers | | `touch.dom.DomTouchAdapter` | `touch.sdl3.Sdl3TouchAdapter` |
| `IGamepads` | Gamepads | | `gamepads.dom.DomGamepadsAdapter` | `gamepads.sdl3.Sdl3GamepadsAdapter` |
| `ITilt` | The device's tilt | | `tilt.dom.DomTiltAdapter` | `tilt.sdl3.Sdl3TiltAdapter` (unavailable) |
| `ISystem` | The device, the clock and the application's directories | | `system.dom.DomSystemAdapter` | `system.sdl3.Sdl3SystemAdapter` |
| `IAudio` | Sound | Yes | `audio.webaudio.WebAudioAdapter` | `audio.sdl3mixer.Sdl3MixerAudioAdapter` |
| `IAudioEffects` | Effects on what voices play | Yes | not built yet | not built yet |
| `IAudioDecoder` | Audio files to samples | Yes | `audiodecoder.webaudio.WebAudioDecoderAdapter` | `audiodecoder.sdl3mixer.Sdl3MixerAudioDecoderAdapter` |
| `IImageDecoder` | Image files to pixels | Yes | `imagedecoder.canvas.CanvasImageDecoderAdapter` | `imagedecoder.stb.StbImageDecoderAdapter` |
| `IFontRasterizer` | TrueType and OpenType glyphs to bitmaps | Yes | `fontrasterizer.canvas.CanvasFontRasterizerAdapter` | `fontrasterizer.stb.StbFontRasterizerAdapter` |
| `IHttp` | HTTP GET | Yes | `http.fetchapi.FetchApiHttpAdapter` | `http.haxehttp.HaxeHttpAdapter` |
| `IFileSystem` | Files on this machine | Yes | `filesystem.browser.BrowserFileSystemAdapter` | `filesystem.native.NativeFileSystemAdapter` |
| `IExport` | A file delivered to the user | | `export.download.DownloadExportAdapter` | `export.filesystem.FileSystemExportAdapter` |
| `IClipboard` | The clipboard: text, and an image as PNG | | `clipboard.dom.DomClipboardAdapter` | `clipboard.sdl3.Sdl3ClipboardAdapter` |

## Using it

```
-lib helix-platform
-D helix-company=<company>
-D helix-product=<product>
```

The two names are required by an application using a system adapter, or SDL3's window, events or audio adapters. They specify where the application's saves and cache are stored, so two applications remain separate, and natively
they name the application to the system. Each is one directory's name. A build without them fails, reporting that they are missing.

Until it is on haxelib, install it and the libraries it depends on from GitHub:

```
haxelib git helix-math https://github.com/whirlinggizmo/helix main libs/math
haxelib git helix-formats https://github.com/whirlinggizmo/helix main libs/formats
haxelib git helix-platform https://github.com/whirlinggizmo/helix main libs/platform
```

An application constructs one adapter for each interface it uses, for its target, and after that uses the interface alone. Native builds
link SDL3: `HELIX_SDL3_LIBRARY` names the library.

## Shaders

A shader is standard GLSL 450, a `.vert` and a `.frag` file. `ShaderCompiler.compile("x.vert", "x.frag")`, in `helix.platform.tools`,
compiles it while the application builds, into the `ShaderSource` that `IGraphics.createShader` accepts on every adapter. What a shader
may declare is in [docs/PLATFORM.md](https://github.com/whirlinggizmo/helix/blob/main/docs/PLATFORM.md).

## Examples

Each example in `examples/` demonstrates one thing, and builds from the hxml files beside it:

```
cd examples/triangle
haxe build-web.hxml                                  # web/app.js beside web/index.html: serve web/ and open it
HELIX_SDL3_LIBRARY=/path/to/libSDL3.a haxe build-native.hxml   # native/Main
HELIX_SDL3_LIBRARY=/path/to/libSDL3.a haxe build-native-gpu.hxml   # native-gpu/Main, drawing with SDL_GPU
```

- `triangle`: a window, its events and one triangle, the loop on both targets.
- `shader`: a compiled shader's texture and uniforms.

Its tests are in `tests/`.

## Documents

- [api/](api/README.md): the API reference, each type on its page. The adapters are listed under `helix.platform.adapters`.
- [llms.txt](llms.txt): a one-page summary for agents: the adapters on each target, a frame, the interfaces, and the names other
  frameworks use mapped to the library's.
- [docs/PLATFORM.md](https://github.com/whirlinggizmo/helix/blob/main/docs/PLATFORM.md): each interface, what it means and what each adapter does.
- [docs/ARCHITECTURE.md](https://github.com/whirlinggizmo/helix/blob/main/docs/ARCHITECTURE.md): interfaces, adapters and what belongs in each.
- [docs/CONVENTIONS.md](https://github.com/whirlinggizmo/helix/blob/main/docs/CONVENTIONS.md): names, units, layout and doc comments.
- [GOALS.md](https://github.com/whirlinggizmo/helix/blob/main/GOALS.md): what the libraries are for.

## Credit

helix-platform's native side stands on others' work, each under its own license, stored beside it; their versions and hashes are pinned
in the repository's `dependencies.json`:

- [Sokol](https://github.com/floooh/sokol), by Andre Weissflog (floooh), through the Whirling Gizmo fork, whose altered headers state so
  at their tops: native graphics on GL. zlib, `vendor/sokol/LICENSE`.
- [SDL 3](https://github.com/libsdl-org/SDL), by Sam Lantinga and its contributors: the native window, input, gamepads, audio and
  SDL_GPU's graphics. Its headers are stored here; the library is the system's, or built or fetched. zlib,
  `vendor/sdl3/LICENSE.txt`.
- [SDL3_mixer](https://github.com/libsdl-org/SDL_mixer), by Sam Lantinga and its contributors: native audio mixing and decoding. zlib,
  `vendor/sdl3_mixer/LICENSE.txt`.
- [stb_image, stb_truetype and stb_vorbis](https://github.com/nothings/stb), by Sean Barrett: image decoding, font rasterizing and Ogg
  Vorbis decoding. Public domain, or MIT, at the end of each header.
- [dr_mp3 and dr_flac](https://github.com/mackron/dr_libs), by David Reid: MP3 and FLAC decoding. Public domain, or MIT No
  Attribution, `vendor/sdl3_mixer/src/dr_libs/LICENSE`.
- [glslang](https://github.com/KhronosGroup/glslang), by the Khronos Group, and [SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross),
  by Arm: the shader compiler's tools, executed as an application builds; their code isn't in builds, and the shaders they produce are
  the application's. BSD-3-Clause and others, and Apache-2.0, in their own repositories.
