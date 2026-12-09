# Roadmap

The order (DECISIONS 40, 53, 60): raygui on helix-raylib (done, DECISIONS 41), then helix-render's stages 1 to 3 (done, and set aside,
DECISIONS 53), then Gyre, a retained engine drawing on helix-platform directly (DECISIONS 97). helix-raylib itself
is raylib 5.5's API, the calls its refusals name, and the extras an application opts into (DECISIONS 60, 61). Whatever follows preserves helix-raylib's size and
speed where docs/benchmarks.md records them.

- **helix-render, set aside (DECISIONS 53)** (directory `libs/render/`, packages `helix.render` and `helix.render.effects`; DECISIONS
  35): built from its agreed API (revision 9) through stage 3 (the renderer and its recorded frame, textures and targets, `Batch2d`,
  `DrawList2d`, fonts and text, `Batch3d` unlit and lit, lights in three.js's units, shadows), and it isn't drawn on by any engine:
  helix-raylib's rebuild on it failed its size and speed gates (DECISIONS 53), and it isn't linked by anything else. It stays on main
  with its checks running, and its stages 4 to 7 (environment maps and the background, post-processing, fog, morph targets) wait for an
  engine that requires it, pulled out of that engine rather than built ahead of it. What was requested of the libraries below it is still
  desired on its own: helix-formats' `GltfMaterial` alpha mode, cutoff, sides, samplers, texture transforms and extensions
  (`KHR_materials_unlit` done), and morph targets; helix-geometry's second texture coordinates, morph targets, mesh groups and `Aabb3d`
  through a matrix. Effects (particles, model passes such as outlines, sprite and ground effects, screen effects) start from
  docs/EFFECTS.md, an inventory of the earlier projects' effects, each judged by other engines and by what the jam's entrants write.
- **The jam, before Gyre's shape is decided:** agents (Sonnet, docs allowed) build the same small 3D top-down survivors-like on
  helix-raylib and on helix-legacy, two or three each, with gear worn from the modular characters' parts (CC0, Quaternius). Measured: tokens,
  time, build failures, bugs, lines written (engine-substitute against game logic), frame time, size, startup, and a change performed
  later by a fresh agent. It determines whether a framework's structure beats a familiar API agents were trained on. Run on Sonnet
  2026-11-06, three a side, a tie but for a quarter less reading on helix-raylib, with the play pass, timing at 200 and the change task
  left. It compared two of our own APIs: the harder control is helix-legacy's docs/TRIAL.md, the same game as a clean room on plain
  TypeScript, on Three.js, Pixi, OpenFL and Godot, to which helix-raylib is added, with this spec in place of the draft's game.
- **Gyre's renderer (DECISIONS 97, 98):** engines/gyre/RENDERER.md, agreed but for its fonts (question 2), built in its ten steps,
  each with its size rung and an example. Gyre draws on helix-platform's `IGraphics` as helix-raylib does, its code cribbed from
  helix-raylib, helix-render and helix-legacy, and a part both engines contain moves down into a shared library once the copies agree.
  Timed against the robots contender, a scene's tree, cull and sort cost 6 to 8% at 400 robots with helix-math's
  matrices and 30 to 43% with raymath's allocating ones, so Gyre's walk uses helix-math's.
- **A batch node for Gyre's 2D slice:** one node holding many quads, which an application writes each frame, so a scene of very many
  sprites doesn't keep a node for each (DECISIONS 102). It is a sprite batch beside retained sprites, as other retained engines provide:
  three.js's `InstancedMesh` draws 200k bunnies in 2.90 ms in a page (docs/benchmarks.md), where Gyre's bunnymark walks, places and
  records a `UiImage` for each (6.76 ms). `UiImageBatch` is built, in the UI: an application sets `quadCount` and writes its quads'
  positions, sizes, turns, regions and tints by index into the batch's arrays, which are written into the quad batch's records in one
  loop. The arrays mark their writes, and a batch without writes draws from a copy on the GPU (DECISIONS 104). `SpriteBatch2d` is
  built too, the same in a 2D layer, its quads placed by the node's world transform through the camera without being written
  again, and both nodes share one implementation (SCENE2D.md step 3). The bunnymark's `gyre-batch` contender draws every bunny with
  one `UiImageBatch`, `gyre-2d` with a `Sprite2d` each in a 2D layer, and `gyre-2d-batch` with one `SpriteBatch2d`, each timed later
  on a quiet machine.
- **Gyre's size, a later pass:** an application whose models are all unlit links the lit path, 3.1 KB gzip (the model and skinned
  rungs' allowance, engines/gyre/RENDERER.md §8). A build define that leaves it out keeps the lit default. A surface shader adds
  about 8 KB.
- **Gyre's debug drawing:** lines, wire boxes, wire spheres, rays and a frustum's edges in a 3D scene, drawn for one frame by a call
  from a step or a frame, each with a color. It shows a collider, a path, a light's range or a camera's view while a game is built. One
  batch of lines draws them after the scene, and an application that doesn't call it doesn't link it. It comes after the 2D slice.
- **Gyre's 2D shape nodes, with the 2D slice (built, SCENE2D.md step 5):** `Rectangle2d`, `Circle2d`, `Line2d` and `Polygon2d`, each
  filled or outlined, in the 2D scene's order with its sprites and through the same quad batch, a shape's quads of the batch's white
  texture, so shapes and imageless sprites next to each other are one draw. `Text2d` draws text in the same order. The UI's rectangle
  stays the UI's. A game drawn from shapes alone, as raylib's examples are, doesn't require an image (the `shapes2d` example). Not built yet,
  as Godot and raylib have them: antialiased edges (Godot's `antialiased`), a line's round joints and caps, a shape's blend other than
  by alpha, and an outline beside a fill in one node.
- **A copy of a file's material following a hot reload:** a copy (`Resources.cloneMaterial3d` of a part's material) retains the values
  it was copied with when the file changes. The file's own materials are read again in place, and the copy draws the file's new image
  only where that image retains its index in the file. A copy that follows would record its source and the values set on the copy.
- **Gyre's behaviors, a later slice (DECISIONS 94):** an addable `Behavior` class, any number on a node, its typed fields its
  parameters, called by the engine each step and each frame, and following its node's `processMode`. `WhenPaused` and `Disabled` are
  added to `ProcessMode` when something requires them.
- **helix-raylib (DECISIONS 16, 19, 20, 21, 38, 72, 75):** raylib's API over the services, merged to `main`. Every raylib 5.5 function is
  in. A page waits where the application calls `EndDrawing`, `WaitTime`, the file calls, the clipboard's and the screen reads, as a
  native build does (DECISIONS 72, 75). raylib's loads are synchronous: natively they read the file during the call, and in a page they
  read a file the Assets extra ensured first (`EnsureAssetsAsync`), any other failing as a missing file does. Shaders are compiled as the
  application builds (`CompileShaderFile`) and loaded with `LoadCompiledShader`. What refuses to compile refuses on purpose, naming
  itself: the loads from memory, `LoadShader` from GLSL, rlgl's GL handles, and what a page can't perform. Next: reloading and
  placeholders under raylib's own names (the assets, resources and objects below). A `Future` of our own over the callbacks,
  cross-target, may serve the managed layer, as Haxe doesn't have one (`js.lib.Promise` is the browser's alone).
- **What an engine costs agents, against raylib C:** Wardens built from its spec costs $2.40 a run in C and $2.51 on helix-raylib
  (docs/trials/results/2026-11-15-wardens-baseline.md). A page build's ensure and the shaders compiled at build time don't cost anything
  once a brief states so (docs/trials/results/2026-11-15-wardens-cost.md). Next is Lanternholm (docs/trials/templates/lanternholm), a
  second game, three.js's shape. Its port to helix-raylib wrote its own shadows (depth packed into a colour target, about 110 lines) and
  particles (billboards moved on the CPU, about 200), which the Lighting extra's shadows, the Shadowmaps extra and the Particles extra
  (DECISIONS 77) now provide. Built from its spec with the extras it costs $3.31 to $4.74 a run and meets 28 to 31 of its 35 items
  (docs/trials/results/2026-11-19-lanternholm.md): each run cast the Lighting extra's shadows and the Particles extra wasn't used in any
  run.
- **The sprite path's per-sprite cost in a page:** the bunnymark at 200k takes 4.54 ms over Vulkan (docs/benchmarks.md) against three.js's
  InstancedMesh at 3.84, both one instanced draw, so what remains is JavaScript a sprite, about 23 ns against 19: the record's twelve
  writes (about 2.5 ms for 200k, measured in isolation) and reading the bunnies' objects (about 2.1). The other texture draws (`DrawTextureRec`, `Pro`)
  still pass through `Frame.quad` out of line, since inlining it everywhere cost 640 B gzip a rung. On the phone
  the robots are script-bound the same way (36 ms of 40 at 100 robots, raylib wasm 30 whole): the draw path's cost per call is the
  mobile item as well.
- **A mesh's attributes in one buffer:** the floor of 2047 of each kind alive (docs/PLATFORM.md) is the native tables' size. A mesh
  takes a buffer an attribute, so interleaving a mesh's attributes into one buffer (helix-geometry's meshes, helix-raylib's Models)
  cuts a scene's count six-fold before the tables must grow.
- **A masked animation blend, in helix-geometry (DECISIONS 47):** helix-raylib's Models extra blends two clips bone by bone
  (`UpdateModelAnimationMasked`), each bone taking the second clip by a weight of its own, with a mask of a bone and its children
  (`GetModelBoneMask`). Still desired: the blend in helix-geometry, for an engine above, as `Animation3d` contains a clip's tracks per
  bone and `Skeleton3d` its rest pose. And a mask of the bones a clip has tracks for, so a clip authored for the legs alone moves the
  legs alone: a clip without a track for a bone populates it with the rest pose at load, so partial clips dilute each other through a
  single blend. Godot's and Unity's animation trees blend by bone masks.
- **Lit sprites (DECISIONS 47, 53):** 2D point and directional lights over a sprite run, a region with an optional normal map
  (Godot's Light2d and CanvasItem normal maps, Unity's 2D lights and lit sprite material, Phaser's Light2d), so a top-down game has a
  torch, a flash and a night. For an engine above, not helix-raylib (DECISIONS 60).
- **raygui on helix-raylib (done, DECISIONS 41):** `helix.raylib.Raygui`, raygui 4.5-dev as raylib 5.5 ships it, every control, its
  style, icons and tooltips, checked against raygui's C by the `raygui`, `raygui_input` and `raygui_values` suites. `.rgs` styles and
  `.rgi` icons load through `GuiLoadStyleAsync` and `GuiLoadIconsAsync` in `Raygui`. Left: rGuiLayout's `.rgl` layouts, and its code
  export through a Haxe code template for helix-raylib, if its custom templates allow one (to be checked). raygui styles only colors,
  borders, text and its icons. Skins from images are helix-raylib's own, in `extras.GuiSkins` (done, DECISIONS 42, 63). rlights is part
  of the Lighting extra (DECISIONS 78). raylib's other companion headers agents recognize, easings (`reasings.h`, whose curves are
  `helix.math.Ease`'s) and physics (`physac.h`), are each an extra when one is requested.
- **Platform proposals queued, for review:** stencil, and the depth tests `Equal` and `GreaterEqual` (helix-render's revision 9).
  Deferred from the vertex formats
  (DECISIONS 33): bone IDs and three.js' skinIndex fed as normalized bytes or shorts and scaled back by the compiler, rounded, as a
  `ShaderCompileOptions` entry; until then they are floats, or a layer owning its shader scales them itself.
  The platform's checks of a pipeline's vertex layout (`PipelineLayout.check`, every graphics adapter, about 0.3 KB gzip) to be trimmed to
  what an adapter would otherwise mishandle silently, once the platform's API is settled.
- **Assets, resources and objects, as the earlier C frameworks layered them (AGENTS.md's prior art: their resource/object model), as
  plumbing a game never calls.** Each engine retains its own names: helix-raylib's `texture.id` becomes a stable handle its table maps to
  the current resource; helix-render's `Texture2d`, `GpuModel` and `GpuFont` are the stable identities, their platform handles
  internal; the helix-legacy engine's and a three.js layer's objects are their own nodes and meshes. The registry is each engine's own,
  not the services': each engine's lifetime differs (Gyre's per scene, raylib's an explicit unload), and an engine's handle refers to
  nothing, then to the services' data, then to the data loaded again, so the services' types don't require a placeholder state (Gyre's
  `ResourceHandle<T>`, decided 2026-12-05). What a registry provides: one resource per path (or generator's parameters), reference counted, replaced in place while the
  application runs (the changed file loaded beside the old, swapped at a frame boundary, a failure retaining the old, as `Shaders.watch`
  replaces a shader), a handle that refers to nothing while it first loads. What each kind shares, as the earlier C frameworks' keyed resources did and as helix-raylib's textures already do
  (`Textures.byPath`, counted by holders, DECISIONS 25): a model file's decoded meshes and their GPU buffers, loaded twice or a hundred
  times one resident copy; an animation file's decoded clips (every frame's pose of every bone, never written once loaded, so the
  plainest case; today each load decodes its own); a font file's atlas texture and glyph table at a size; a sound file's decoded wave,
  each Sound its own playback (raylib's `LoadSoundAlias` by hand); one compiled program per distinct source pair, each Shader record's
  locations its own; music never, a stream being one playback; images never, a load being a mutable copy as raylib's is. Each engine's
  per-load records stay as its API has them; the sharing is underneath. After the jam, which measures the engine as it is.
- **A file's text, read through the assets.** `Assets.readText(path, read)` is added beside `read`: the file's bytes are decoded as
  UTF-8 (`Utf8Text`), with a byte-order mark and an invalid sequence handled in one stated way, and a `String` is delivered. Every
  engine above the services would otherwise write its own. A type isn't added for it. A text usable while it loads is an
  engine's handle to it (Gyre's `ResourceHandle<TextData>`).
- **A pack of an application's assets, deferred:** one file created at build time from an asset directory, downloaded with a page or
  installed beside a native application, and opened as a read-only file system. A `ManifestCache` accepts it as shipped files, so a
  packed file at the hash the server's manifest lists is read from the pack, and only a changed file is downloaded. A page's first visit
  then costs one request for its assets. The format, the tool that writes it and the file system that reads it are to be designed.
- **Multi-channel signed distance fonts (msdf, and mtsdf):** an msdf glyph retains sharp corners at large sizes, where a one-channel
  distance field (`FontKind.Distance`) rounds them as the glyph is magnified. An mtsdf glyph also carries a true signed distance in
  alpha, for outlines and shadows. To build: a `FontKind` for a 3- or 4-channel atlas, its shader (the median of the three channels as
  the distance), and the font baker (`FontBaker.bake`) producing both, its edges colored at corners as msdfgen colors them. Prior art:
  fontgen for Heaps, Yanrishatum's, as forked at `robknopf/fontgen`, which calls msdfgen through ammer. Today an msdf or mtsdf .fnt is
  refused by the services' `Fonts.loadBmFont`, and read by helix-raylib as an ordinary glyph atlas, as raylib reads one.
- **Services features an engine requires and helix-raylib now reaches the platform for:** the mouse cursor (shape, visibility, lock) on
  `Mouse`, gamepad vibration and mappings on `Gamepads`, and a clipboard service.
- **The layer above the services:** constructs the platform and the services for a target, executes the frame in order and ends with the
  saves written, so an application isn't aware of any of that; its spec is the `Main.hx` the services trial's three agents each wrote the
  same way. Whether it presents a known API or an engine's is GOALS' open path.
- **Separate repositories:** each library and engine in a repository of its own, each engine pinning a library version, once the
  platform has remained stable through a second consumer and is versioned.
- **Audio effects, low priority:** the API is agreed and committed (`IAudioEffects`, `AudioEffect`, PLATFORM.md's plan, and helix-services'
  `AudioEffects`, `Effect` and `Analyser` with their bodies unimplemented). Still to build: the two adapters (`WebAudioEffectsAdapter`,
  `Sdl3MixerAudioEffectsAdapter`) and the services' bodies, for an engine above. Before they are built, the services' `Effect` is to
  become an object for each kind of effect, with properties: a base class `AudioEffect` (its group, `bypassed`) and a class for each
  kind (`LowPassEffect`, `ReverbEffect`, `DelayEffect`), as helix-render's `BloomEffect` is a `ScreenEffect`. A property is then clamped
  to its range, an effect can't be set to another kind, and an application doesn't name the platform's enum. How an effect is faded
  is decided with it. raylib doesn't have effects of its own, so helix-raylib
  doesn't have a call for them (DECISIONS 60). Its applications write them as audio processors (`AttachAudioStreamProcessor`,
  `AttachAudioMixedProcessor`), which helix-raylib refuses, as they execute on the audio thread.
- **A compiled shader per dialect, low priority (DECISIONS 54):** `CompileShaderFile` writes every dialect into one file, so a page
  fetches GLSL 410 and SDL_GPU's code it never reads (about 13 KB raw a shader, 3 KB gzip). Each graphics adapter would name the
  `ShaderSource` field it reads (an `IGraphics` member, a platform interface change for review), `CompileShaderFile` would write a file
  for each (`glow.glsl300es.shader`) and the loads would fetch the running adapter's, so a new adapter's dialect doesn't require a
  table above the platform.
- **Networking:** a platform contract per transport, policy in a service above, netcode above that. `IHttp` issues requests. Next,
  `IWebSocket`'s adapters, its contract being in the platform (docs/PLATFORM.md). A connection to a server, reliable and ordered: opened
  with its URL and protocols, sending text or bytes, closed with a code and a reason, what arrived on the platform's threads delivered at
  `poll`, as `IHttp` delivers, each message with the time it arrived (taken in the browser's event or on the native thread, so netcode
  reads when it arrived, not when the frame reached it); in a page on the main thread, where the browser already does the network's work
  off it, a Worker reserved for the work off the frame that physics requires (helix- legacy's ARCHITECTURE.md drew it so). Its adapters:
  `DomWebSocketAdapter`, the browser's WebSocket API, in a page, named as the other browser APIs' adapters are, and
  `HaxeWebSocketAdapter` natively, Haxe's sockets with the TLS hxcpp ships and the protocol's handshake and frames in Haxe on a thread,
  as `HaxeHttpAdapter` is written; it doesn't require anything to install (goal 6). Tested against a local echo server on Node and
  natively: a scripted exchange, a server closing first, a frame split across reads, a large binary message. Above it a service for
  policy: reconnecting with a backoff, queuing while disconnected, heartbeats. After it, `IWebTransport`, for fast games: one connection
  to a server over HTTP/3 transporting datagrams, unreliable and unordered, and streams, reliable and ordered and many at once. In a page
  the browser's WebTransport (`DomWebTransportAdapter`), so without Wasm; natively a QUIC library (msquic, quiche or ngtcp2) through the
  C binding, its native half alone, as QUIC requires TLS 1.3, which hxcpp's TLS predates; WebSocket the fallback where a browser lacks
  it, WebRTC's data channels only for peer to peer. Later, and netcode above the transports (state synchronized, prediction and rollback,
  lobbies), with the user's vfstudio and vfcore for ideas.
- **helix-box2d's next parts (DECISIONS 88):** what Box2D 3.2 calls experimental (the character mover and its joints, recording and
  replay) once a release calls it stable, in Box2D's names. Physics off the frame (a Web Worker in a page, a thread natively) waits
  for a game to require it.
- **helix-jolt's next parts:** `CharacterVirtual`, then wheeled vehicles, then ragdolls and soft bodies, each in JoltPhysics.js's
  names; physics materials and callback filters; `StateRecorder`, for rollback.
- **Pathfinding, the binding's second library:** grid A* and flow fields in Haxe, for tile and top-down games; a navmesh for 3D
  through the binding, Recast building it from a level's geometry (ahead of time, or once at load) and Detour querying it (paths,
  raycasts, the nearest point, DetourCrowd steering many agents, their positions read back in bulk), C++ behind a C file of its own,
  as Jolt; hxDaedalus (Haxe, 2D) benchmarked against it first. The test: agents cross a level the same way on both targets.
- **SDL3 with the platform:** a native build requires only Haxe and hxcpp (goal 6), so the platform haxelib ships the pinned SDL3 per
  system, or its build fetches it, in place of naming a library with `HELIX_SDL3_LIBRARY`.
- **What a user executes, in Haxe (CONTRIBUTING's Tools):** a user with the haxelib builds page and native applications without
  Python. Two tools are outstanding. Packaging for Android is a Python tool on the `android-spike` branch (`tools/build_android.py`),
  and is rewritten in Haxe under `helix.platform.tools` before that branch is merged. Starting a project (a template with its hxml
  files, executed by `haxelib run`) doesn't exist yet, and is written with Gyre's first template. A native build with the haxelib
  alone is verified on a machine without the repository's prerequisites.
- **Gestures:** the services' `Gestures` detects a tap, a double tap, a hold, a drag, a swipe and a pinch, from the mouse and the
  fingers alike. Still desired: two fingers' pan and twist, as helix-legacy's touch gesture had them.
- **A UI toolkit beyond raygui, HaxeUI first:** components, layouts and styles at Godot's Control and Theme's reach, through the DOM in
  a page and in Electron and drawn by helix natively, one Haxe API over both. Measured first: what haxeui-core adds to a page, and
  whether HaxeUI drawn by helix natively performs as well as HaxeUI on the DOM.
- **From a jam game's friction log (F numbers), for the layers that own them:**
  - helix-scene: `find` by name and kind, `addChildAt`, `getChildIndex`, `removeChildAt`, `contains` (F1, F2, F4); text pivot or
    vertical align (F20); a sprite retaining its sheet and index across a reload (F56); a matrix transform, so skew (F57); a pointer
    that never hovers from a finger (F63); the stage's default font (F66); 3D picking through a function registered when a 3D layer
    is added, not a hardwired 3D renderer (F74); reparenting that preserves the world transform (F44).
  - helix-render's size ladder: a 2D-only rung (`Batch2d` and text, without `Batch3d` or lighting) and a rung with UI and a pointer
    (F74).
  - helix-legacy's engine: an event queue (F3); splash, loading screen and transitions executed as halves, suspended until a condition
    (F7-F11, F41, F42); `Collect2D`/`Collect3D` taking a region or factory, a parent and `cancel` (F37, F70, F71); a loader over the
    services' loads, fonts too (F39, F75); a camera that follows in 3D (F44).
  - A UI library: input from the events, not a retained `Input` (F12); keys down at a reset ignored alone (F13, F14); aligned slider
    tracks (F15); wrapping labels (F58); list rows beyond text (F59); a modal dialog (F60); drawn panel borders (F68); a frame that
    preserves its layout (F69).
  - Physics: bodies with circle contacts (F18) and spheres against meshes (F44).
  - Tooling: hot reload and the runner's statics and setup (F26, F27, F29, F45); a pinned release and the starter's `init` (F30, F36);
    an autopilot feeding the events, fingers too, its failures not timeouts, a `wait` with `atMost` (F31-F33, F50, F72); dev and
    release output separated (F34); one ignore list for copied assets and manifests (F61); a minified release without Node in a
    user's path (F73, GOALS 6).
  - helix-geometry: polygon triangulation returning indices, for textured polygons and extruded outlines (F23, F24); circle-vs-segment,
    rectangle and polygon contacts with normal and depth (F18).

## Known size leaks

What a rung's `@:adds` or an application's bytes indicate an application links without naming (docs/CONVENTIONS.md, "An application links only what it names"):

- helix-raylib's `LoadImageFromMemoryAsync` and `LoadMusicStreamFromMemory` choose by their `fileType`, as raylib's do, and
  `LoadWaveAsync` and `LoadWaveFromMemoryAsync` by a name or type known only as the application runs: raylib's API, so they stay. And in
  a page its assets are created over the server and its cache whatever an application loads: it can't be determined from an
  application's calls whether it reads anything from the server.
