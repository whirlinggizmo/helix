# helix-services

What a game application requires over [helix-platform](../platform/README.md) that isn't drawing:

| Package | What |
|---|---|
| `helix.services.time` | `Time`: the game's time, scaled and paused, its timers, real time beside it, frames a second, and a frame rate aimed for |
| `helix.services.input` | `Keyboard` (with typed text and repeats), `Mouse`, `Touch`, `Gamepads` and `Tilt`: each device's inputs down or pressed this frame; `Gestures`: taps, holds, drags, swipes and pinches; `Actions`: names bound to several of them |
| `helix.services.assets` | `Assets`: files by path, from a file system (`FileSystemSource`) or downloaded from an HTTP server (`ServerSource`) and retained as its cache decides: revalidated by the server's ETag and Last-Modified (`RevalidateCache`), trusted (`TrustCache`), stored for the run (`MemoryCache`), or identified by the server's manifests, shipped files read in place (`ManifestCache`); an application links only the sources and caches it constructs |
| `helix.services.audio` | `Audio`: sounds loaded whole, streamed or generated from samples, their lengths, queues of samples played as they are added, voices played in groups with fades, their positions moved |
| `helix.services.images` | `Images`: image files by path, or images inside other bytes, decoded into pixels, or decoded for the GPU so a page never stores their pixels |
| `helix.services.models` | `Models`: glTF, GLB and OBJ models by path, with the files they name (buffers, material libraries) and their images decoded for the GPU, as meshes and materials |
| `helix.services.tilemaps` | `TileMaps`: maps created in Tiled (.tmj) by path, with the tilesets they name in files of their own and the images their tilesets, tiles and image layers name, decoded, an image's transparent color rendered transparent |
| `helix.services.fonts` | `Fonts`: TrueType and OpenType fonts rasterized onto an atlas at a size, and BMFont files |
| `helix.services.window` | `Window`: the platform's window as the application draws in it, a design size fitted to the window (letterboxed, pixel-perfect, stretched or expanded), fullscreen with the windowed size and position to return to, resizes, and the window retained between runs |
| `helix.services.saves` | `Saves`: small values stored between runs, set before they are read if required |
| `helix.services.config` | `Config`: the options the application was started with |
| `helix.services.shaders` | `Shader` and `ShaderVariants`: GLSL compiled while the application builds and identified by name; `ShaderValues` and its kin: values by handle as `IGraphics.draw` accepts them, layered over defaults, shared blocks and scenes; `ShaderPrograms`: programs and pipelines on the GPU; `Shaders`: shaders replaced in place when their files change |

## Using it

```
-lib helix-services
-D helix-company=<company>
-D helix-product=<product>
```

The two names are required. They specify where the application's saves and cache are stored, so two applications remain separate, and
natively they name the application to the system. Each is one directory's name. A build without them fails, stating so.

Until it is on haxelib, install it and the libraries it depends on from GitHub:

```
haxelib git helix-math https://github.com/whirlinggizmo/helix main libs/math
haxelib git helix-formats https://github.com/whirlinggizmo/helix main libs/formats
haxelib git helix-platform https://github.com/whirlinggizmo/helix main libs/platform
haxelib git helix-geometry https://github.com/whirlinggizmo/helix main libs/geometry
haxelib git helix-log https://github.com/whirlinggizmo/helix main libs/log
haxelib git helix-services https://github.com/whirlinggizmo/helix main libs/services
```

An application polls each service that responds later once a frame, with the platform's adapters provided to it: `Assets`, `Audio`,
`Images`, `Saves`, `Time` and the input devices are `IPollable`. One never polled never responds.

```haxe
var assets = new Assets([new ServerSource("", httpClient, new RevalidateCache(downloads))]);
// each frame:
httpClient.poll();
downloads.poll();
assets.poll();
```

## Examples

Each example in `examples/` demonstrates one thing, and builds from the hxml files beside it, as the platform's do:

- `time`: one timer.
- `input`: one action, bound to a key and a gamepad button, over the keyboard and the gamepads.
- `touch`: every finger, by its id, as it lands and lifts.
- `config`: one option read.
- `saves`: one value loaded, set and written.
- `assets`: one file loaded.
- `audio`: one sound loaded and played.
- `fades`: a group fading its voices in, then `master` fading everything out.
- `stream`: one long sound played as it's read, as music is.
- `patch`: shipped files patched from a server, by its manifests (`ManifestCache`): before any file is stored, with the same manifests,
  after the server is updated, with the connection lost, and after a manifest removes a file, whose copy is deleted; only what changed is
  downloaded.
- `quad`: a shader compiled into the application, its values set by handle over defaults, drawn with `IGraphics` directly.
- `reload`: the same shader with its file, replaced in place when the assets detect that it changed.

Its tests are in `tests/`.

## Tools

A library's tools execute while the application builds, as Haxe in the compiler, in `helix.services.tools`:

- `AssetManifests.write`: the manifests `ManifestCache` reads, written over the directory the application's files ship in.
- `ShaderBlockCompiler.compile`: a shared block's values created from its declaration alone.
- `FontBaker.bake`: a TrueType or OpenType font baked at given sizes into a BMFont's `.fnt` and a gray PNG page, or a distance-field
  atlas, which `Fonts.loadBmFont` and Gyre's `Resources.loadBmFontData` read without a font rasterizer. The glyphs are the native
  rasterizer's, and each font is read back through `Fonts.loadBmFont` and compared before the build continues. The baker is a native
  application, built with hxcpp into the user's cache the first time, so hxcpp and its C++ compiler are required, for a page's build
  too. A font is baked again only when the font, its sizes or its options change.

```haxe
FontBaker.bake("fonts/ui.ttf", "assets/fonts", [20, 32]);
FontBaker.bake("fonts/ui.ttf", "assets/fonts", [48], {distanceField: true, codepoints: "32-126"});
```

The API reference is [api/](api/README.md), one page per package. [llms.txt](llms.txt) is a one-page summary for agents: how the services
are constructed and polled, their load calls, and the names other frameworks use mapped to the library's.
