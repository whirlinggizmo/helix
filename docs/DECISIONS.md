# Decisions

Why things are the way they are, numbered, in order.

1. **A library above the platform starts as its API, not a prose spec.** Its types and members with their doc comments are written
   first, agreed and tried before any implementation, and the doc comments are its spec. A prose spec says again what the doc comments
   say, and drifts from them: `IFileSystem`'s comments still said a page's root could be the server after docs/PLATFORM.md said
   otherwise, and two of the build trial's agents went looking for that file system. The same trial built every adapter right from the
   reference, the READMEs and the examples alone, with no spec.
2. **Each service is constructed on its own,** from the contracts it needs, as the platform's adapters are: no hub holding all six. A
   program carries only what it constructs. Both Opus agents of the build trial's second run did this; the Sonnet agent built a hub
   and said one each would fit better.
3. **An input action is named by a string:** `actions.bind("jump", Keyboard(Space), Pad(0, South))`, `actions.isPressed("jump")`. Names are what a settings file or a
   rebinding screen holds.
4. **Assets keeps its own cache on both targets,** IndexedDB in a page and the cache directory natively, with cache modes (revalidate by
   the host's Cache-Control, trust the copy, off) and manifests. The browser's HTTP cache gives revalidation alone, may evict a large
   file between runs, and would make a page behave apart from native; HeliX's assets found every mode necessary.
5. **A sound loads two ways:** decoded whole (`load`, for effects) or played as it's read (`stream`, for music), as HeliX had them.
6. **Saves writes at its poll:** `set` queues a change, and the next `poll` writes everything set that frame as one file, one write in
   flight at a time; `flush(done, failed)` starts the pending write at once, never blocking. A page's end (`IWindow.onClose`, at
   pagehide) can start a write that never finishes, so little is left pending for it.
7. **`Actions.bind` takes its bindings as a rest argument,** one call binding one or several. With one signature for one binding and
   another for an array, or an abstract taking either, Haxe can't resolve `Keyboard(Space)` without `Binding` imported, and the
   services trial's one compile failure was that import; with every argument a `Binding`, it resolves.
8. **Assets takes an options object:** `{sources, ?httpClient, ?cacheFileSystem}`. The HTTP client and the cache belonged to every
   server source and were passed to each; once, named where they're built, each reads as what it is. A source is `FileSystem(fileSystem)`
   or `HttpServer(url, ?cacheMode)`, each named for where the files are; the cache mode is the source's, as one server's
   files may be trusted while another's are revalidated.
9. **Movement is read as one capped vector:** `Actions.computeVector(left, right, up, down, ?out)`, its length held to 1, so a keyboard
   diagonal is no faster than a straight line and a stick pushed partway stays partway. Two of the services trial's agents read two axes
   and moved diagonals 1.41 times as fast. It puts helix-math under helix-services, which costs a program nothing it doesn't call.
10. **The wiring is the next layer's, not the services'.** Which adapter per target, who polls whom, and how a program ends with its
    save written are the same in every program the trials produced; by goal 1, what has to be explained before use is the API's to
    fix, and the services stay the pieces a game reads. What can be designed out of them is: `Input` reads the last `IEvents.poll`, so
    their order is free.
11. **A server's manifests make shipped files patchable.** A game that patches lists its server first and its shipped files after
    (`[HttpServer(url, Manifest), FileSystem(shipped)]`): online the server's version wins, offline or for a file the server doesn't have the
    shipped one answers. A shipped file its manifests list at the server's hash is read in place, so a first run downloads only what
    changed. The shipped tree carries the same manifests (`AssetManifests` writes both at once, as the same tree), since a file system
    has no size or time to keep a run-time hash honest, and hashing a file to stream it would read it whole. A server's manifests are a
    cache mode of its own (`Manifest`), not looked for by default: in a page every request for a manifest a server doesn't have is a
    404 in the console, which reads as an error, and a flag or bit field beside the mode would allow combinations that mean nothing
    (manifests with Off). A `Manifest` server without one is warned about and treated as Revalidate. The tree is HeliX's, wgrender-c's
    and libwgt's, where an unchanged directory is known from its parent alone. None of them seeded from
    shipped files; each read local files in place and never checked them.
12. **Each input device is a contract of its own,** built over the events: `IKeyboard`, `IMouse`, `ITouch`, `IGamepads` and `ITilt`,
    each adapter constructed over the events adapter of its API and adding to its one stream, so the order between devices is kept.
    A device a program doesn't construct isn't listened to, read or linked: tilt inside the one events contract had cost every page
    its code, and every page polled its gamepads. The services' devices take the stream and their platform device (`new
    Keyboard(events, keyboard)`), so the stream isn't offered under a device's name and a missing device fails at compile time. The
    first press stays the events' own, heard without any device. Natively the tilt is an SDL adapter that reports `Unavailable`: SDL
    reads motion sensors on Android, iOS and Windows, which a mobile build would take up.
13. **On-screen controls aren't a service.** `Touch` is the fingers as state, by id, as Flixel's `FlxTouch` is. A touch region (an
    on-screen button) and a floating touch stick, which HeliX bound in its actions, are placed in the game's units on its visible area,
    drawn, and kept clear of its buttons, none of which the services have; another engine would place and draw its own. Flixel keeps
    them in `flixel.ui` as sprites (`FlxVirtualPad`, `FlxVirtualStick`), and Lime and OpenFL have none. Where they go is open; reading
    `Touch` and implementing `IActionDevice`, they'd be read by `Actions` as the devices are. Taps, flicks and two-finger gestures
    interpret the fingers and come as their own service.
14. **Typed text is the platform's, and a text field isn't the services'.** Only the OS turns keys into characters (the layout, dead
    keys, an input method) and shows a phone's keyboard, so `Event.Text` and `IKeyboard.textInput` are the platform's, as Lime's
    `onTextInput` and `textInputEnabled` are. Typing a name in trial 8 needed more than a frame's characters: Backspace with its
    repeats, Enter to end, the game's keys left out meanwhile, which is a text field, a UI control (Flixel's `FlxInputText`). The
    services' `Keyboard` reads keys alone.

15. **Platform and services are constructed; the layers above may wear a known engine's API.** The libraries were split so an engine
    above gains their small size, and so a game on it needs no knowledge of them: it is written against an API agents were already
    trained on (GOALS 1), mirrored exactly where it is provided and missing, not altered, where it isn't, so a gap is a compile error. A
    mirrored API may need what platform and services refuse: owning the loop (a page calls its program each frame), or a hub every
    program touches (Flash's `stage`, Godot's `Input`) building a feature when first asked for it. So the rule that a program constructs
    what it uses binds platform and services, and the layers above carry what a game uses, through what it references. What the
    familiar API costs is measured by a size ladder against the same programs written on the services.

16. **raylib is the API to mirror first, as helix-ray.** A trial asked fresh agents to write one small game from memory against five
    engines' APIs (Godot 4, OpenFL with Away3D, Heaps, Pixi with three.js, raylib), each use checked against the real reference: all
    were 94% right or better, so memory didn't separate them; raylib (99.1%, 16 of 20 jobs written alike) combined the best memory
    with high agreement and a shape nearest ours (no stage or hubs, the program's own loop). helix-ray mirrors raylib 5.5 exactly, by
    raylib's names: a build macro runs raylib's `while (!WindowShouldClose())` as a frame in a page; the program's files are loaded
    before `main` so loads answer at once; raylib's GLSL is compiled as the program builds, for every backend. Three fresh agents wrote
    the game in 2D, then with a 3D view, from raylib knowledge alone: 0 to 2 compile errors each, every one a raylib function missing
    here (since added); all six played in a page and natively. It uses the services (input, time, saves, assets, audio, images) and
    helix-math (`Matrix3D`), and the platform for drawing. Tried on the branch `raylib-slice`, and merged to `main` on 2026-11-03,
    the user's call: raylib 5.5's API complete, its parity suites against raylib's C passing, checked on Linux and Windows.

17. **Images and Matrix3D go below the mirror.** What any engine would take as it is moved out of helix-ray: image files decoded into
    pixels became the services' `Images` (no GPU, so services still doesn't draw), and raymath's matrices became helix-math's
    `Matrix3D` (helix-math's style, rotations through `Trig`), both agreed as APIs and tried by fresh agents first. Drawing stays in
    helix-ray until a second consumer makes a drawing library worth its own place.

18. **The libraries are zlib, crediting what they stand on.** As raylib, SDL and sokol are: a built program owes no notice, a copy of
    the source keeps it, the disclaimer as MIT's. Each library carries its LICENSE, and others' licenses beside their code in a folder
    per project (`vendor/<project>/`), as each is published from its own directory; haxelib.json says BSD, as haxelib has no zlib. Each
    library's README credits what it includes (helix-platform: Sokol, SDL, SDL3_mixer, stb, dr_libs, the shader tools; helix-ray and
    helix-math: raylib, whose small guessable API is the work helix-ray is built on; helix-ray: par_shapes, for raylib's generated
    meshes), in place of a repository-wide notices file.

19. **helix-ray loads as raylib does, and says what a page can't.** raylib's loads answer at once and own what they load, with no
    sharing, deferred upload or async. helix-ray keeps the API and changes what it can underneath: a file loaded twice shares its GPU
    copy (textures, a model's meshes and textures, a decoded sound), freed by its last unload; textures and meshes go to the GPU at
    their first draw; natively each load reads its file when called. A page can't read synchronously, so it loads before `main` the
    files its program names (a string in its sources equal to a file's path, the files a named glTF points to, and the folders of
    `-D helix-ray-preload`), and a load of anything else refuses with how to bring it in. `LoadTextureAsync`, `LoadModelAsync`,
    `LoadSoundAsync` and `LoadFileTextAsync`, helix-ray's own, answer when ready on both targets, after which the plain load answers
    at once. Swapping a placeholder in under the plain loads was weighed and left out: sizes and bounds read at load would be the
    placeholder's (all three 3D trial agents fitted the camera to the model's bounds); placeholders belong to a managed layer, as
    librl has them. Every raylib and raymath function helix-ray lacks is a macro that refuses to compile, naming itself, so a program
    knows it remembered raylib right. The defines are helix-ray's: `helix-ray-files`, `helix-ray-native-root`, `helix-ray-preload`.

20. **A page's loads are asynchronous, said by the compiler.** DECISIONS 19's preload, files found by scanning the program's sources for
    their paths, guessed at build time what only a run knows: a file not preloaded may be in memory by its load, brought in by an
    earlier async load or the program's load callback, and a computed name was missed silently. Folders named for preloading, raylib's
    own way, still guessed. So a page build refuses `LoadTexture`, `LoadModel`, `LoadSound` and `LoadFileData` where they are written,
    "LoadTexture: Synchronous loading is not supported. See LoadTextureAsync()": short, naming the way, raising no new question.
    Natively they load at once, as raylib's do, and the `...Async` loads work on both, so a program for both uses them. A page reads
    nothing before `main` but the saves, when the program uses them; `LoadFileText` and `FileExists` still answer from the saves, and
    `LoadMusicStream` streams. Faking synchronous loads in a page, which would let raylib code build for it unchanged, waits for a
    trial of how agents take to the async loads (ROADMAP).

21. **raylib's synchronous reads don't compile on any target.** DECISIONS 20 refused them in a page alone, so a program that built
    natively failed when built for a page: one program, two codes. Now `LoadTexture`, `LoadModel`, `LoadSound`, `LoadFileData`,
    `LoadFileText` and `FileExists` refuse everywhere, and later `LoadMusicStream` (it didn't wait, but in a page a missing file read as
    valid until its download failed; `LoadMusicStreamAsync` answers once the stream opens or fails), with the signature of the call to use, "LoadTexture: Synchronous loading is not
    supported. See LoadTextureAsync(fileName:String, loaded:Texture2D->Void, ?failed:String->Void)", so an agent needn't look it up.
    Each is a macro in `Raylib` whose body returns `helix.platform.macros.Build.unsupported(message, macro (null : T))`: the
    message is reported where the program calls it, all such calls in one build, and the call keeps raylib's result type, so nothing
    after it is typed wrong because of it; the message is in the source an agent reads. Haxe's `#error` fires wherever the file is
    read, called or not, `@:deprecated` only warns, and `@:require` refuses but leaves the call `Dynamic`, which errors again at its
    first use. In a section the function is marked `@:unsupported("message")`, which `gen_raylib` writes as the macro, checking the
    signature the message names against the call's own. `@:unsupported` is for what helix-ray won't have, by design (these loads,
    rlgl's GL objects), and `@:unimplemented` for what it doesn't have yet (`Build.unimplemented`), so an agent can tell a dead end from
    a gap. `gen_raylib` reads the sections as the compiler describes them (`haxe -xml`, and a macro for the facades' own macro
    functions), not by matching their text. Nothing is read before `main`, and no scan of the program's sources
    decides what: the saves are read when first used. `SaveFileText` and `SaveFileData` need no answer, so they stay raylib's; a write
    made before the saves are read is held and made after, so it wins over what was kept. `LoadFileTextAsync` asks the program's text
    callback, then the saves, then fetches, so what `SaveFileText` wrote reads back a frame later. Faking synchronous loads in a page,
    still on the roadmap, would bring them back on both targets at once. What helix-ray doesn't have yet is declared from raylib's own
    description of its API (`ray/vendor/raylib/raylib_api.json`, and `raymath_api.json` made by raylib's parser), with raylib's
    signatures and `@:unimplemented("LoadImage: Not implemented")`, so an agent reading the source sees what raylib has; a struct
    helix-ray has no type for (`Image`, `Font`, `Wave` and the rest) is generated with raylib's fields until it is written by hand.

22. **raymath is apart from `Raylib`, as in raylib.** raylib.h declares none of raymath's functions; a C program that calls
    `Vector2Add` includes `raymath.h`, and raylib's own examples do, so an agent trained on raylib knows to. helix-ray's `Raymath`,
    generated from the `RMath` section as `Raylib` is from the others, is that header: `import helix.ray.Raymath.*;` beside
    `Raylib`'s. The trial agents used raymath through `Raylib` alone, as the README then told them; the async trial shows whether
    they import `Raymath` unprompted. The sections are private to helix-ray, as raylib's `.c` modules sit behind its headers.
    rlgl is apart the same way (`#include "rlgl.h"`): `Rlgl`, from the `RRlgl` section, has its matrix stack, immediate drawing and
    render state over helix-ray's frame, its constants, and refuses its GPU objects (vertex arrays and buffers, framebuffers, GL ids),
    which helix-platform has no GL to give. Its API description, `rlgl_api.json`, is made from `rlgl.h` by raylib's parser, as
    `raymath_api.json` is.

23. **Geometry is a library of its own, helix-geometry, over helix-math.** helix-math holds the values every layer computes with (vectors,
    matrices, quaternions, transforms, bounds, curves, trig, random numbers, colors), depending on nothing. What is built of them as
    objects in a world went to helix-geometry when meshes came: the cameras, the frustum, rays and what they meet, meshes made and changed,
    and the tests on 2D shapes. A mesh library would have doubled helix-math's weight for programs that only need its values; the
    cameras went with the rays, since a camera makes the ray a pointer picks with. A mesh is helix-geometry's `Mesh3D` everywhere:
    helix-services' models hold their meshes as it, each with its material's index beside it, so a file's mesh and a made shape are one
    type. helix-ray keeps raylib's own meshes and ray tests (par_shapes' vertices, raylib's box normal), which helix-geometry's are not.

24. **helix-ray speaks raylib 5.5 and behaves as raylib's latest release.** Its names and signatures stay raylib 5.5's, the version
    agents know best: a release takes a year or two to gather the code and examples a model learns from, and 5.5 sits on an API
    largely unchanged since 4.x. Its behavior is the latest release's (6.2 now, a tag, not the development line) wherever raylib has
    since fixed a bug and the 5.5 signature still holds: the glTF bind pose from the inverse bind matrices, skinning under non-joint
    parents, animated normals, a glTF material's metallic-roughness image split into its roughness and metalness maps, a ray not
    meeting a sphere behind it. A change that is a choice rather than a fix (parameters reordered,
    a range changed) stays 5.5's, as it would break code written for 5.5. helix-ray's API is raylib 5.5's alone: a later release's
    functions arrive with the version bump, not before. One is kept ahead of it, on trial: `UpdateModelAnimationEx`, 6.2's blend of
    two animations; the next agent trial asks for a blended animation, to see whether agents reach for it. Each behavior taken is checked against that release's own C, as 5.5's were,
    so each function has one oracle: the later release's C where a fix was taken, 5.5's everywhere else. Taking a later release's API,
    when agents know it as well as 5.5's, is a version bump: the API changes, and every caller with it (rule: no backward
    compatibility).
    Where even the latest release is broken (it crashes, reads past its arrays, or draws what GL refused), helix-ray fixes it rather
    than reproduce it, and lists the fix here: a cubemap read from a cross or a row that comes with mipmaps gets each face's own
    mipmaps (6.2 makes them magenta); `SetShaderValueTexture` binds a cubemap to a `samplerCube` (raylib binds it as a 2D texture,
    which GL refuses, so it draws black); a GIF frame `LoadImageAnimAsync` reads that is disposed of to the previous frame has its
    rectangle put back as it was before the frame was drawn, on every frame (stb_image does so for the second frame, and from the third
    reads before its own buffer, so raylib draws whatever memory lies there); `ExportFontAsCode` writes a font of any size (5.5's writes into a 1 MB buffer, past its end
    for an atlas compressing to more than about 170 KB); `rlGetMatrixProjectionStereo` and `rlGetMatrixViewOffsetStereo` give a zero
    matrix for an eye other than 0 and 1 (rlgl reads past its two). OBJ and MTL reading keeps its own list (28).
    helix-ray is raylib 5.5 as configured with `SUPPORT_GIF_RECORDING 0`: Ctrl+F12 records nothing (5.5's default records the window to
    a GIF, a debug key rather than an API, which 6.2 removes). GIF loading stays as 5.5's (`SUPPORT_FILEFORMAT_GIF 1`).
    A raylib call is done when it returns. Where the platform can refuse a call or applies it later, that can't hold, so the call is
    a candidate for an Async form, as the loads are (19, 20, 21): helix-ray's own `...Async(...args, ?done, ?failed)`, `done` once the
    change is granted, `failed` with the reason (logged as raylib's warning would be when omitted), and raylib's form `@:unsupported`,
    naming it. Each call is decided on its own. The window's requests are the first: `ToggleFullscreenAsync` and
    `ToggleBorderlessWindowedAsync`, as a page grants fullscreen only in a key press, click or tap and a window manager in its own
    time, so `IsWindowFullscreen` says the new state once the window has changed, not when the call returns. The window's other
    requests followed once `IWindow` answered each with `done` and `failed` (natively on SDL's matching event, failing after a second
    where the window manager ignores it): `SetWindowSizeAsync`, `SetWindowPositionAsync`, `SetWindowMonitorAsync`,
    `MaximizeWindowAsync`, `MinimizeWindowAsync`, `RestoreWindowAsync`, `SetWindowFocusedAsync`, `SetWindowOpacityAsync`,
    `SetWindowMinSizeAsync` and `SetWindowMaxSizeAsync`. Then the calls whose outcome comes later on any target: `DisableCursorAsync`
    and `EnableCursorAsync` (a page locks the mouse only soon after a press), `SetClipboardTextAsync` (a page writes the clipboard only
    with the keyboard), `TakeScreenshotAsync` (read back as the next frame ends, `done` once the file is written or downloaded), and
    the writes: `SaveFileTextAsync`, `SaveFileDataAsync` and every raylib export through them (`ExportDataAsCodeAsync`,
    `ExportAutomationEventListAsync`, `ExportImageAsync`, `ExportImageAsCodeAsync`, `ExportFontAsCodeAsync`, `ExportMeshAsync`,
    `ExportMeshAsCodeAsync`, `ExportWaveAsync`, `ExportWaveAsCodeAsync`). raylib's `bool` for a write said whether it was written; the
    Async form's `done` says the same, once the saves have written it (21's "need no answer" no longer holds: a page's write is kept
    a frame or more later, or not at all), or once the program's save callback has returned true. `SetWindowState` and
    `ClearWindowState` stay raylib's: here they only set flags, and ask nothing of the window.

25. **helix-ray counts what a model holds, following ownership, where raylib leaves it to the program.** raylib's `UnloadModel`
    frees a model's meshes and its maps arrays and never a texture or shader, so a C program frees those itself, or leaks them; Haxe
    has no destructor to lean on, and a model loaded from a file shares its textures and GPU buffers with the file's other loads, so
    helix-ray counts holders instead. A texture is counted by each holder: the program from each load that made it (`LoadTextureAsync`,
    `LoadTextureFromImage`) until `UnloadTexture`, and each material map it is assigned to (`MaterialMap.texture` is a property: the
    map keeps a copy of the record, retains the new texture and releases the old). A shader the same: the program from `LoadShader`
    until `UnloadShader`, and each material given it (`Material.shader` a property alike); the default shader and texture are never
    freed. A material and a mesh are counted the same way: the program from the call that made it (`LoadMaterialDefault`, `GenMesh*`,
    a `Mesh` made by hand) until `UnloadMaterial` or `UnloadMesh`, and each model whose `materials` or `meshes` holds it (both are
    abstracts over arrays, written by index as raylib's are, each write retaining the new element and releasing the old).
    `LoadModelFromMesh` takes over the program's hold on its mesh, as raylib programs don't unload a mesh given to a model. A material
    reaching 0 lets go of its maps' textures and its shader; a mesh reaching 0 lets go of its GPU buffers. Each is freed when its last
    holder lets go, and a release of something already at 0 does nothing. `UnloadTexture` or `UnloadShader` given a material's copy
    (`UnloadTexture(model.materials[0].maps[0].texture)`) lets go of one of the program's holds when there is one, else of that
    material's own, which it then doesn't let go of again. A file's loads share its textures and GPU buffers through a cache keyed by
    its path that holds no count: every load, the first included, takes its own counts on what it shares, and the file leaves the cache
    with its last load, so a later load reads it again. `UnloadModel` releases the model's counts, so nothing leaks. Where this differs
    from raylib: a texture or shader copied out of a material and used after its model is unloaded is freed (raylib leaks it); a
    material or mesh shared between models works (raylib's C frees it twice); and a texture or shader a program gives a material and
    never unloads stays while it lives, where raylib's `UnloadMaterial` frees it.

26. **An index ends in `Index` and a count in `Count`, so a name says which it holds.** A bare noun read as the thing itself:
    `GltfNode.mesh` was the mesh's index in `GltfFile.meshes`, `Skin3D.bones` the bones' indices in the skeleton's, `WavFile.channels`
    the number of channels; a reader had to open the doc comment to learn it was a number, and of which kind. Now a whole number naming
    a position in an array ends in `Index` (an array of them in `Indices`), and one naming how many ends in `Count` (`Counts`), fields
    and parameters alike (docs/CONVENTIONS.md, Names). A mesh's vertex indices keep glTF's and raylib's `indices`, the one name every
    reader of a mesh knows; a number of bytes is a size, named for its unit (`capacityBytes`); a handle, an id or a slot keeps its own
    noun. helix-ray's raylib types keep raylib's names (`Model.meshMaterial`, `BoneInfo.parent`). `tools/check_names.py` holds each
    field and parameter whose doc comment calls it an index or a number of things to the rule, reading Haxe's XML description.

27. **helix-ray reads glTF, GLB and OBJ models, and not IQM, VOX or M3D.** raylib's `LoadModel` also reads Inter-Quake Models, MagicaVoxel
    files and Model 3D files, and `LoadModelAnimations` IQM's and M3D's animations. They are rare beside glTF and OBJ: the tools that
    make models export glTF and OBJ, and a program that has an IQM, VOX or M3D file can convert it, where each format kept would be a
    reader to write, check against raylib's C and carry. `LoadModelAsync` refuses a file of one of them with a message saying it isn't
    supported and naming the formats that are, so an agent learns it at once rather than meeting a model with no meshes.

28. **helix-ray reads OBJ and MTL files as raylib does, except where raylib's reading is broken.** helix-formats' `ObjFile` and `MtlFile`
    read what a file says: every `g` and `o` line, a value the file doesn't give as null, a face of 1 or 2 corners, a corner naming a
    line the file doesn't have. helix-ray makes of that what raylib 6.2's `LoadOBJ` and raylib's `LoadMaterials` make with
    tinyobj_loader_c, quirks too, and the `obj_62` and `obj` parity suites hold it to raylib's C: a mesh at every `g` or `o` line with
    faces after it, a group's start counted in `f` lines against triangles, a face of 1 or 2 corners counted and giving no triangles,
    a material's `Kd`, `Ks` and `Ke` black where it gives none and its `Ns` 1, `map_Bump` not read (only `bump` and `map_bump`), a corner naming what the file lacks read as 6.2 reads it ((0, 0, 0), (0, 0), (0, 1, 0)) and one naming a line after
    its face read, an empty file read as one raylib can't read. Where tinyobj_loader_c's reading is broken (it reads outside its
    buffers or uninitialized memory, misreads a form the OBJ or MTL format gives, or reads one name two ways), helix-ray reads the file
    as the format has it. Each fix, checked against tinyobj_loader_c's source; none has a parity case, as raylib's side can't be
    declared to differ:
    - **A face of more than 5 corners** is a fan like any other. tinyobj's `parseLine` gives up on one, leaving the line's command
      uninitialized, and `tinyobj_parse_obj` reads it anyway (5.5's assertion stops the program instead); one of more than 16 corners
      overruns its stack array.
    - **A line longer than 4095 bytes** is read. `parseLine` gives up before setting the command's type, which is read uninitialized.
    - **A `g` or `o` line naming nothing** starts a group, as any such line does. tinyobj reads one only when a space or tab follows
      the keyword, and then, with nothing after it, looks for the name's end past its line buffer (`length_until_newline` given a
      length of 0); an `mtllib` line naming nothing alike.
    - **A material's name is the rest of its line, spaces at its ends taken off, in `newmtl` and `usemtl` alike.** tinyobj reads
      `newmtl`'s first word (`sscanf` into a 4096-byte buffer, which a longer name overruns, and which an empty one leaves
      uninitialized) and `usemtl`'s whole rest of line, so a name with a space in it, or a `usemtl` line with a space after its name,
      never finds its material.
    - **A material is found by its name.** tinyobj's table compares the names' djb2 hashes alone, so of two names that hash alike
      (`Ez` and `FY`) the later takes the earlier's place.
    - **An `mtllib` line naming several libraries** names each, as the format has it, and the last is read. tinyobj takes the line as
      one file's name, spaces included, and opens none; a library whose own name holds a space can't be named, as the format has it.
    - **A texture's path** is what follows its options (`-s`, `-bm` and the rest), resolved against its library's directory. tinyobj
      takes the rest of the line after one character as the name, options and spaces included, so a texture with options, or two
      spaces before its name, isn't found; and raylib resolves it against the OBJ file's directory in `LoadOBJ` and the working
      directory in `LoadMaterials`, so one library finds different textures by the two.
    - **A `#` after a statement starts a comment.** tinyobj reads an `f` line's comment as corners numbered 0 (`my_atoi` of a word),
      which its `fixIndex` makes the first position, and a `usemtl`, `mtllib` or texture line's as part of the name.
    - **A color of one value** (`Kd 0.5`) is that value three times, as the MTL format has it; tinyobj reads green and blue as 0. A
      `spectral` or `xyz` color is skipped; tinyobj reads its words as numbers, 0 for a word.
    - **A number with no digit before its point** (`.5`, `-.25`) is read; tinyobj's `tryParseDouble` fails on it and gives 0.
    - **An .mtl file whose lines end in `\r` alone** is read line by line; tinyobj reads it with `fgets`, as one line.

    A file that breaks the format is refused, not read as tinyobj's lenient parse makes it: `LoadModelAsync` fails, and a library
    refused leaves its model with the default material (logged), `LoadMaterialsAsync` failing on it. These aren't raylib's bugs but
    files no format allows, refused whole with the line named: text holding a NUL byte (tinyobj stops reading at it), a word that isn't a number where one is due (tinyobj's 0, or its leading digits), a `v`
    line of other than 3, 4 or 6 values, a `vt` of none or more than 3, a `vn` of other than 3, a corner not of OBJ's forms, a corner
    numbered 0 (tinyobj's first), an `f` line with no corners (tinyobj copies two uninitialized corners), a `usemtl` line naming
    nothing (tinyobj keeps the material before); in an .mtl file a `newmtl` line naming nothing, a color of 2 values, a number
    missing, an `illum` not a whole number, a texture line naming no file.

    Text is UTF-8 when its bytes are, and otherwise Latin-1, each byte the character of its value, as older tools write their
    system's 8-bit encoding (Windows-1252 among them); tinyobj compares names' bytes, so names match in both as they do in raylib
    (`obj_62`'s latin.obj). A path stays characters: helix-platform's file systems take a String, which hxcpp hands POSIX as UTF-8
    and Windows as UTF-16, and a browser fetches as a UTF-8 URL, so no target can be handed a lone byte 0xE9. A Latin-1 library's
    `café.png` is the file named `café.png` in the system's own spelling: found on Windows, where that name is UTF-16, on a page,
    and on Linux and macOS when the name is UTF-8, as unpacking and copying tools write it; raylib's `fopen` there looks for the
    name's raw bytes instead. Paths stay text because that is what engines give: SDL3's file I/O takes UTF-8, Godot, Unity and
    Unreal take Unicode strings, and a page fetches a URL; only languages' own libraries (Rust's `OsStr`, Python's surrogate escapes)
    keep a path's raw bytes. It is the one difference kept on a file the formats allow that isn't raylib's bug; no parity case shows
    it, as each side's file is spelled apart.

29. **A model's reader is chosen as the program builds, from its file's name.** `LoadModelAsync` read glTF, GLB and OBJ files, choosing
    the reader by the name's extension as the program ran, so every program loading a model carried both: a glTF-only program carried
    the OBJ and MTL readers (ray/tests/sizes' 6-model). `LoadModelAsync` is now a macro in `Raylib`, as `LoadShader` is: a name known as
    the program builds (a constant, or constants joined with +) calls its extension's reader alone, so dead-code elimination drops the
    other; a name known only as the program runs calls the one choosing then, which brings both. helix-services' `Models.load` chose by
    the extension too, so it was removed for `loadGltf` and `loadObj`, and helix-ray's glTF reader calls `loadGltf`: any engine on the
    services carries only the readers it calls. The loads of an image file choose its GIF reader so (`LoadImageAsync`,
    `LoadTextureAsync`, `LoadFontAsync` and `LoadImageAnimAsync` by the name, `LoadImageFromMemoryAsync` and
    `LoadImageAnimFromMemoryAsync` by the type), so a program naming no GIF file carries no GIF reader. Two size trades follow from
    it, where raylib differs. A GIF texture an OBJ's .mtl file names isn't read (the map gets no texture, as for a file that can't be read): its name arrives as the program runs, so reading it
    would link the GIF reader into every program loading a model (glTF 2.0 names only PNG and JPEG images, so a glTF model never
    needs it). And an image's format is picked by its file's extension or the type given, never by its bytes as stb_image's is, as
    sniffing them would link every decoder into every load. raylib's API is unchanged: a program
    names its files as raylib's do, and a constant name is what raylib's programs write. Rejected: a define (`-D helix-ray-no-obj`),
    which a program has to know to set and which fails only as it runs when set wrong; a call registering a reader, which raylib's API
    doesn't have; a reader built when first used (AGENTS.md).

30. **A program links only what it names, and the size ladders check it.** An audit of the ladders' builds (`-dce full`) found code
    every program carried that it never asked for, each reached from something that always runs or a choice made as the program
    runs: helix-ray's poll read every drop, so a window cleared each frame linked the assets, the HTTP client, the caches, the image
    decoder, `Images` and `Models`; its frame's end called the screenshots through a field it tested; `InitAudioDevice` polled the
    streams' topping up; a sound's length read every format's headers; the saves, the manifests and the actions linked `Type` to test
    a value. Each is now reached only from the call that asks for it (`DroppedFiles`, `Runtime.imaging` and `modelling`,
    `Frame.ended`, the first `SetAudioStreamCallback`, a native download's `Sound.measureFrom`), behaving as before; ray 1-window went
    from 26.6 to 22.0 KB gzipped, 8-audio from 88.4 to 78.7. CONVENTIONS, "A program links only what it names", is the rule: a
    library chooses an implementation from what the program wrote, never a run-time string, extension or enum value; an optional collaborator is reached through a hook
    its call installs, never a typed field tested for null; no run-time type inspection or `@:keep` in a library; a layer wearing a
    run-time-choosing API narrows it as the program builds (29). It names what still chooses at run time as known, not fixed. The
    check is `tools/measure_sizes.py --check`, through the compiler: each rung's `Main` declares in `@:adds` what it adds, and its
    build's `-xml` (what dead-code elimination kept) and a macro reading `@:keep` as written (`-xml` marks every kept type so) fail a
    rung linking what no rung up to it declares. Rejected: a table of each rung's packages in the tool, apart from the program it
    describes; matching the JavaScript's text for class names, which breaks on the next minifier or name mangling.

31. **Shaders above the platform are one services package, and the platform reflects what it compiles.** Shader work was done twice
    (helix-ray's `ShaderMacro` and `Program`, the helix-draw draft's `ShaderCode` and `ShaderValues`); `helix.services.shaders` does it
    once, agreed as an API over five rounds of cold-start trials (fourteen agents) before any of it was written: compiling while the
    program builds (`Shader.compile`, `compileText`, `ShaderVariants` for features, `makeExpr` for a library's macro); knowing a shader
    by name through handles found once (`getUniform`, `getUniformPath`, `reserveUniform`); values kept as `IGraphics.draw` takes them,
    layered over a base by reference with copy on write, shared blocks (`ShaderBlockValues`) and scenes (`ShaderScene`), snapshots for
    a batcher; typed classes generated by build macros (`ShaderValueClasses`); programs and pipelines held and rebuilt at the frame's
    start (`ShaderPrograms`, nothing built inside a frame); files replaced in place through the assets (`Shaders.watch`,
    `Assets.watch` and `notifyChanged`), one signal (`reloadCount`). The platform took what it needed as accepted proposals: the
    reflection as documented output (`ShaderBlock.members`, `ShaderSource.attributeTypes`), `compileText` with `ShaderCompileOptions`,
    structs and arrays and floats with integers in std140 blocks on every adapter (WebGL2 uniform buffers; sokol's GL setting each
    member itself, as sokol_gfx's own layout computes offsets from a flat member list and can't hold a struct's padding, nor `mat2`,
    `mat3`, `uint` or `bool`), loose uniforms gathered into `helix_uniforms` by a strict text step over glslang's preprocessed output, a
    block both stages declare alike one block, blocks numbered per stage (0 to 3 each, as SDL_GPU binds them), unfed attributes reading
    constants, the flip naming its uniform's place, the include extension enabled, the clip-scale wrap, and a draw refusing a pass's own
    target. Integer vertex attributes (proposal 7) were left undecided: `ivec` inputs are reflected and refused where a layout would feed
    them. helix-ray's shaders are the service's, its `ShaderMacro` keeping only raylib's adaptations. Rejected: compiling while the
    program runs (megabytes of compiler in a page, GOALS 2); names at the setters (a lookup a draw); a second reflector in each
    library; sokol_gfx's uniform blocks with padding members (sixteen members a block, and no struct, `mat3`, `uint` or `bool`).

32. **A wave keeps its file's rate and raylib 5.5's sample size, and reads what 5.5's default build reads.** `LoadWaveAsync` decoded
    every compressed file at 44100 Hz as floats, read FLAC and refused QOA, where raylib 5.5's `LoadWave` keeps a file's rate, gives
    Ogg 16-bit samples, MP3 32-bit floats and QOA 16-bit, and refuses FLAC (its config.h leaves `SUPPORT_FILEFORMAT_FLAC` out). The
    platform's `IAudioDecoder.decode` takes the rate to decode at, and helix-ray reads the file's from its header
    (`AudioHeader.readSampleRate`) and asks for it, so nothing is resampled; the platform reads no headers, so a program decoding for
    a clip at 44100 links none of it (a first draft's 0 for "the file's own rate" had every decoding program carry the header
    reader); Ogg's floats are made 16-bit as stb_vorbis makes them; QOA is helix-formats' port of qoa.h; FLAC is refused as 5.5 refuses it, matching its default
    configuration rather than fixing anything, and so is FLAC music (`LoadMusicStreamAsync`, `LoadMusicStreamFromMemory`). Decoders that read an MP3's LAME tag (SDL3_mixer's dr_mp3 0.7.4, Chromium's) trim the
    encoder's delay and padding and skip the tag's frame, where 5.5's dr_mp3 0.6.39 decodes every frame; helix-ray hides the tag from
    the decoder (Chromium still drops its frame, put back as the silence 0.6.39 decodes it as), so the frames are 5.5's on every
    target, and rounds the floats to 16 bits and back as 0.6.39 does (minimp3's SSE and scalar roundings), so natively they are 5.5's
    bit for bit (the `waves` parity suite). Chromium also ends an Ogg Vorbis stream early (by tens of frames, measured),
    so a wave's length is the stream's own (its last page's position) and what the browser left out is silence. The reader is chosen as
    the program builds, from a constant file name or type, as a model's is (29). Rejected: padding a trimmed MP3 back by the tag's
    numbers, as first proposed (silence where 5.5 has the decoder's own samples).

33. **A vertex attribute has a format, from the set every backend shares.** Attributes were floats alone, so layers above uploaded
    bytes as floats (helix-ray's colors four floats a vertex, its immediate vertex 48 bytes). `VertexAttribute.format` is a
    `VertexFormat`: `Float1` to `Float4`, `Half2`, `Half4`, and the normalized `UByte4Norm`, `Byte4Norm`, `UShort2Norm`, `Short2Norm`,
    `UShort4Norm` and `Short4Norm`, each read by a float input: the formats sokol_gfx, SDL_GPU (Vulkan, Direct3D 12, Metal) and WebGL2
    all have, as WebGPU does, each mapping one to one onto their enums. Offsets and strides are multiples of 4 and a stride at most 255,
    WebGL's limit made the platform's so a layout made in a page is made natively. One check (`adapters/shared/PipelineLayout`) holds
    the rules for every adapter and refuses a format fed into an integer input (`ShaderSource.attributeTypes`), which nothing checked
    before. helix-ray takes raylib's own layouts: a mesh's colors raylib's 4 bytes, the immediate vertex raylib's 36 bytes, and
    `UpdateMeshBuffer` writes color bytes where raylib does. Rejected: a (type, count, normalized) triple as GL and three.js spell it
    (most combinations refused by prose and each adapter's check); bytes or shorts read unnormalized as floats ("scaled": raylib's bone
    IDs, three.js' `skinIndex`, glTF's quantized positions), which only GL and WebGL2 have, as a platform format. Deferred: such inputs
    fed normalized and scaled back by the compiler, rounded; bone IDs stay floats until then.

34. **A render target's samples are chosen apart from its depth.** `createRenderTarget` multisampled a target exactly when it had depth,
    at the screen's count, so raylib's render textures (a depth buffer, one sample) were multisampled under an MSAA window and a target
    without depth (three.js' `samples`) could not be. It takes `msaaSampleCount`: 1 for none, 0 (the default) for the screen's, a count
    rounded down to the nearest the GPU draws the format with, up to `getMaxRenderTargetMsaaSampleCount(format)`, and never refused for
    being more than the GPU takes. A GPU need not take every power of two (lavapipe takes 1 and 4), so each adapter rounds to a count the GPU
    reports for the format. helix-ray's `LoadRenderTexture` asks for 1. SDL_GPU on NVIDIA's Vulkan driver (595.104 on Linux, 537.58 on
    Windows' RTX 2060) loses the device when a multisampled pass is followed by one of fewer samples in a command buffer (validation and
    synchronization layers clean, lavapipe fine), so the adapter submits what it has recorded before such a pass. Rejected: a target's count read back after it is made (the
    limit answers the question before); one limit for windows and targets (a browser's canvas count is its own choice).

35. **helix-render draws for the engines above, judged by a raylib layer and a three.js layer, and is built in stages from its API.**
    Its API was drafted whole (nine revisions; types and doc comments, no code, typechecked against the libraries below) and tried by
    cold-start agents three times: five trials of revision 6 (a 2D game, a 3D scene, custom shaders, a raylib layer, a three.js layer),
    three of revision 7 (custom shaders, raylib, three.js) and a raylib layer of revision 8; each round's findings changed the API, not
    the prose. What was agreed: one `Renderer` over `IGraphics` creating what is drawn (textures, targets, cube textures, meshes,
    models, fonts, environment maps) and recording the frame, drawn at `endFrame` (shaders built, then shadow passes, target passes in
    the order begun, the screen's); a target read and then drawn into again copied on write, as raylib's frame shows it; `clearTarget`
    recorded in order, a batch open or not; `beginFrame`'s clear optional (the platform always clears, and a swap chain need not keep
    the last frame, so black is the portable "not cleared"). `Batch2D` for 2D programs and `Batch3D` for everything else, raylib's 2D
    included (rlgl is one 3D batch under matrices: wire and point modes, shaders and stereo reach its 2D), both filling one set of
    shader names so one shader serves both and a material; draw state kept across `begin`s and frames as rlgl's, `resetState` putting
    it back; `transform` and `customData` written into the vertices, splitting nothing; shapes drawn from `shapeRegion`, a white texel
    on a sheet or atlas (`Texture2D.writeWhiteTexel`, raylib's `SetShapesTexture`), so shapes join the sprites' or the text's GPU draw;
    one shader for every font kind. Views (`View3D`, `beginViews`): each draw recorded once and drawn once a view, culled, lit and
    shadow-fitted for them all (raylib's stereo, three.js's ArrayCamera and WebXR); `View3D.isInView` at any time, for a layer culling
    its scene before the batch opens. Points: one pixel is the platform's `Primitive.Points`, larger, attenuated (three.js's
    `size × (viewportHeight / 2) / -z`) or textured ones and wide lines squares made in the vertex stage. Colors: a target's format says
    what it holds (RGBA8 and the screen sRGB, RGBA16F linear); 3D works in linear light, one `exposure` and `toneMapping` on the
    renderer for a direct draw and a resolve alike; the batch draws, and an `Unlit` material with `colorSpace` Srgb, multiply as stored
    (a 0x80 tint on a 0x80 texel gives 0x40, as raylib). Shaders are helix-services' (31): a program's draws through its `ShaderValues`,
    compiled by the type owning the vertex stage (`compileShader` for a fragment stage over helix-render's, `compileShaderStages` for
    both, `Batch3D.makeShaderExpr` for a layer's macro), every shader compiled with `clipScale` and `points`, the `View` and `Lighting`
    blocks shared through their includes (a shader declaring a name loose is written it per draw), names `Shader.withNames` gives
    filled as declared ones, clip planes cut by wrapping a fragment stage's `main`; no variants for a program's material (instancing
    by unfed attributes' constants, skinning and morphing by uniforms); bones and morph deltas in data textures (no 4 KiB block
    limit). Per-draw mesh state as one `MeshState3D` (helix-ray mirrors rlgl's global state in one; the materials stay as three.js
    expects them). Light in three.js's units, every light starting at π; four shadings; at most 4 casting lights, texel-snapped
    directional maps with cascades, bias in texels with a normal offset; HeliX's CPU environment bake, bloom and screen effects carried
    over. What the layers keep is named in the draft's tables: helix-ray its parity (raylib's exact vertices, `BLEND_ALPHA`, the
    default font's data, locations, high-DPI scissor), a three.js layer its scene graph, sorting, render lists and what needs MRT or
    cube targets. Rejected: a renderer-level pass per eye (draws recorded twice); a shapes flag in the vertex in place of a white texel
    (a program's shader would see it); a per-draw `colorSpace` on `Batch3D`; VSM shadows; a mask target for `toneMapped` off in a
    linear frame. It is built in stages, each member of a later stage throwing and naming it: 1, the renderer, textures and targets,
    the 2D batch and lists, text, and `Batch3D`'s unlit work; 2, lit materials and lights; 3, shadows; 4, environment maps; 5,
    post-processing; 6, fog; 7, morph targets. Asked of the libraries below and not yet there: `Font2D.kind` and kerning pairs and a
    `Font2D` from glyph data (helix-services), `GltfMaterial`'s alpha mode, cutoff, sides, samplers, texture transforms and
    extensions, and morph targets (helix-formats), `Mesh3D`'s second texture coordinates, morph targets and groups (helix-geometry),
    Euler orders, an object's `lookAt` and `Bounds3D` through a matrix (helix-math); and of the platform, a render target's own
    sample count, more depth tests, depth bias, stencil and a sampled depth.

36. **Assets knows a kept copy by its label, and its sources and cache policies are classes the program constructs.** `Assets` took
    an enum of sources (`FileSystem`, `HttpServer(url, ?cacheMode)`) and an options object (8), and tested `AssetCacheMode` as it
    ran, so every program with a server linked the manifest reader, the shipped trees and `haxe.crypto.Sha256`, and one reading only a
    file system linked the server's downloading; and every download was hashed, in every mode, `Off` too, for a hash only `Manifest`
    ever compared. HeliX hashed every download; the earlier C frameworks (wgrender-c, libwgt) hashed only a download a manifest lists,
    and HeliX's was the regression. Now `new Assets([sources])` takes `FileSystemSource(fileSystem)` and `ServerSource(url, http,
    cache)`, the cache a `RevalidateCache`, `TrustCache`, `MemoryCache` or `ManifestCache(fileSystem, {manifestName, shipped})`, the
    shipped trees given to the cache rather than inferred from the sources after it. A copy is current by its label: the server's ETag,
    Last-Modified and freshness (Revalidate, Trust), or the manifest hash it was checked under (Manifest). The one hash left is a
    download a manifest lists, once, before its label is written beside it: only it catches a CDN edge or a half-finished deploy serving
    the old bytes under a new manifest (option C, labels with no hash, would keep them under the new label). Kept copies and shipped
    files are never hashed, as none ever were. A record carries the byte count, and a replacement deletes the old record, writes the
    bytes, then the record, so no failed or interrupted write leaves a label beside bytes it doesn't describe (the old order, bytes
    then record, could serve new bytes under the old ETag after a rollback); a read with no record, or bytes of another size, downloads
    again, and a record of the old shape (no size) reads as none. 404 and 410 remove both, a directory's new manifest deletes the
    copies of the names it dropped as it arrives, and `deleteCopy(path)` deletes every server's copy of a file. `Assets` is
    `IPollable`: what it answers with nothing of the platform's to wait on (a held file, a refused path) answers at its `poll`, which
    the program calls each frame, so `MemoryCache` needs no file system to answer later through. Measured (`tools/measure_sizes.py`,
    gzip): a program reading a file system alone adds 0.7 KB for the assets; a server with a `RevalidateCache` 18.6 KB where 21.7 was
    (render's text, shapes and mesh rungs and helix-ray's from the texture up 3.0 to 3.3 KB smaller); `ManifestCache` adds 3.9 KB,
    `Sha256` and the manifests with it, and `measure_sizes --check` holds that only it links them. The `IHttp` contract's `done` meaning
    the whole body is checked against a server that closes early (`tools/platform_checks.py http`), in a page and natively. Deferred:
    a listed download hashed off the main thread (`crypto.subtle`, a platform contract to propose), and a listed file streamed while it
    downloads.

37. **An HTTP request fails after an idle timeout, and a page checks a body against its Content-Length.** Natively a request had
    `sys.Http`'s 10 seconds a read, and its connect none (hxcpp's connect ignores the socket's timeout, waiting minutes on Linux); in a
    page none at all, so a stalled server held a request until the browser gave up, if it did. Now `get` takes `?idleTimeout`, 30
    seconds by default on both targets: a request that receives nothing for that long fails, while it connects, waits for its head, or
    between parts of its body, and one that keeps receiving never does (a total timeout would fail a large download on a slow
    connection). 30 seconds outlasts a mobile network's connect retries (a lost SYN is sent again after 1, 3, 7 and 15 seconds) and a
    busy server's first byte. Natively the sockets connect without blocking and wait with `select`; https copies `sys.ssl.Socket`'s
    connect after its own wait. The name's lookup isn't timed, as it can't be on the thread that makes it. In a page a timer, reset at
    the head and each part, aborts through the request's `AbortController`; it starts only once the request is among the adapter's
    first six to its origin, since a browser queues the rest behind its six HTTP/1.1 connections and a timer from `fetch` would fail
    the seventh of seven slow downloads. `dispose` now ends each request as its abort does, where it aborted the controllers and let
    their rejections call `failed`. `done` meant the whole body natively but not always in a
    page: Chromium answered a connection closed mid-head 200 with an empty body, and Firefox a cut gzip body as whole. So a page checks a
    body that ends against its `Content-Length`: by the Resource Timing entry's `encodedBodySize` (the bytes as sent, so compression
    doesn't matter) where the page may read the entry, or by the bytes read where the response is the page's own origin's and
    uncompressed. Chromium adds the entry a task after the body ends, so a check with neither waits one task, once. A response from
    another origin without `Timing-Allow-Origin` hides both its sizes and its `Content-Encoding`, and calls `done` unchecked: guessing
    from the bytes read would fail a server's gzip of an incompressible file, whose body decodes shorter than its `Content-Length`. The
    page's Resource Timing buffer is doubled whenever it fills, since a full one drops each new entry; clearing it would take other
    code's. Checked by `tools/platform_checks.py http`, its server now serving the page so the cases are asked of the page's own origin
    and of another, in Chromium and natively (Firefox by hand: it passes the same cases).

38. **What helix-raylib adds to raylib's API is in `helix.raylib.extras`, a module for each raylib module or feature, and a program
    reaching for raylib or the page is pointed to it.** `Raylib`
    held raylib 5.5's API and helix-raylib's own `...Async` calls side by side, so an agent reading it couldn't tell raylib's from ours,
    and what a game needs from the device and the page (a phone's notch, the URL's options, touch or mouse, orientation, tilt) had no
    place at all: a game reached for `js.Browser` behind `#if js`, one target's code. Now `Raylib` (with `Raymath` and `Rlgl`) is
    raylib 5.5's alone, with the fixes 24 lists, and the package `helix.raylib.extras`, each module imported apart as `Raymath` is
    (`import helix.raylib.extras.Textures.*;`), holds everything helix-raylib adds, written as raylib writes its own: every `...Async` load, request and
    write (moved, not aliased: `Raylib.*` no longer has them), and `GetWindowSafeArea` (in the screen's coordinates, as
    `GetScreenWidth` measures), `GetRunOption`, `IsPlatformWeb`, `GetPlatformOS`, `IsTouchScreenAvailable`, `IsFinePointerAvailable`,
    `IsWindowCloseable`, `IsFullscreenAvailable`, `SetScreenOrientationAsync` and `GetScreenOrientation` (with `ORIENTATION_ANY`,
    `ORIENTATION_LANDSCAPE`, `ORIENTATION_PORTRAIT`), and the tilt (`EnableTiltAsync`, `DisableTilt`, `GetTilt`, `SetTiltRange`,
    `CalibrateTilt`), each over helix-platform's `ISystem`, `Device` and `IWindow` and the services' `Tilt`, answering on every target
    rather than failing to compile where a target has no such thing. The tilt is made when a tilt function is first called, so a
    program that calls none links none of it (30). It was one class, `Extras`, until it reached 73 calls and 848 lines; now it is a
    package, by one rule: the async versions of raylib's calls are in one module for each raylib module, named for it (`Textures`
    for rtextures', `Text`, `Models`, `Audio`), rcore's split three ways, as it alone would be some 50 calls (`Window` for the window,
    cursor, clipboard and screenshot, `Files` for the files, `Device` for the device and the page). A feature helix-raylib adds
    on its own is a module of its own, never added to an existing one (audio effects, when they come, are `extras.AudioEffects`). The
    names follow CONVENTIONS.md's plural and singular. Each module is generated by `gen_raylib` from its own section
    (`RWindowAsync`, `RFilesAsync`, `RTexturesAsync`, `RTextAsync`, `RModelsAsync`, `RAudioAsync`, `RDevice`), as the other facades
    are. Their shared answers are in `helix.raylib.internal.Answers`. `gen_raylib` fails a module over 300 lines, and one holding a static
    variable with an initializer, which every program importing it would link. An agent writes raylib from memory and reads the
    compiler, not the docs, so the compiler points the way: every refusal naming a call of an extras module names that module's import
    ("LoadTexture: Synchronous loading is not supported. See LoadTextureAsync(fileName:String, loaded:Texture2D->Void,
    ?failed:String->Void) in helix.raylib.extras.Textures (import helix.raylib.extras.Textures.*;)"), which `gen_raylib` checks, the
    module named the one holding the call; emscripten's calls that raylib's web programs make
    (`emscripten_set_main_loop`, `_arg`, `emscripten_cancel_main_loop`, `emscripten_run_script`, `_int`, `_string`,
    `emscripten_get_now`, `emscripten_sleep`) are refusals in `Raylib`, each saying what to write instead (raylib's own loop, which
    runs in a page; the `extras.Device` call that answers the script's question; `GetTime`); and a program whose own code reaches the host
    for what the extras answer (the page's location or `URLSearchParams`, `Sys.getEnv`, `matchMedia`, `maxTouchPoints`,
    `screen.orientation`, `env(safe-area-inset-*)`, `deviceorientation`, the page's storage and fullscreen, in code or in a
    `js.Syntax.code` string) builds with a warning at each place, worded as a refusal is and naming the call and its module's import, when built with `-D helix-raylib-host-warnings` (the user's call: off by default, as a person
    reads this README and may reach the host on purpose; on for an agent writing raylib from memory, which a trial sets, and A/B'd
    there against refusals alone). The warning reads the typed program after typing (`helix.raylib.internal.HostReach`, run
    by the library's `extraParams.hxml`), never the source's text, and looks only at files outside the libraries' class paths, so it
    costs a program that doesn't reach the host one walk of its own code. Rejected: keeping the `...Async` calls in `Raylib` beside
    raylib's (an agent can't tell which are raylib's), aliases in both places (no backward compatibility), and one `Extras` class
    for everything, which grows past reading as each feature lands.

39. **helix-render's frame is a command stream, kept lean, and helix-raylib moves onto it only if it costs no size or speed.** The
    recorded frame (35) is a list of commands for each pass, each an opcode and its arguments appended as the program draws, and
    played in order at `endFrame`: shadow passes, then target passes in the order begun, then the screen's. A target read and then
    drawn into again is one copy command. What only some programs use is linked only when used: the pipeline choice, disposal, the
    checks, `Batch3D`'s setup and the shader cache. Its costs were weighed and accepted: an error found at `endFrame` rather than at
    the call, arguments copied into the stream, a read in the middle of a frame (a screenshot, a pixel) waiting for the passes before
    it, a resource freed only after the frame that uses it, passes depending on each other in recording order, a frame's latency of
    one recording, and a harder trace when debugging. They are what rlgl's own batch and the earlier C frameworks' frame commands
    already pay. helix-raylib's `Frame` is the same idea, written for raylib alone. helix-raylib is rebuilt on helix-render only if each
    size rung grows by at most 1 to 2 KB gzip and `tools/compare/compare.py` finds the bunnymark no slower than docs/speed.md records. Otherwise it keeps
    its `Frame`. Rejected: drawing at each call (a render texture drawn into after the screen has begun needs its pass first, which
    raylib allows), and a retained scene inside the renderer (helix-scene's job).

40. **The order: raygui, its skins, helix-render's stages, helix-raylib on helix-render, then helix-scene, and Gyre's shape waits on
    the jam.** raygui depends on nothing helix-render adds. It draws through helix-raylib's calls, it rounds out the API agents know,
    and the jam needs a UI that agents don't hand-roll, so it comes first. raygui styles only colors, borders, text and icons. Skins
    from images (nine-slice textures for each control and state, image buttons) are what Godot, Unity and Phaser give, so helix-raylib
    adds them in `extras.GuiSkins`, a feature of its own (38), drawing through raygui's controls so their signatures stay raygui's.
    Their drawing moves into helix-render's `Batch2D` when helix-raylib moves onto it, where a retained UI uses it too. helix-render's
    stages come next, then helix-raylib on it under 39's bar, then helix-scene, the retained mode both Gyre and a three.js-style engine
    sit on. Gyre is a sibling of helix-raylib, never built on it: raylib's API has no lights, shadows or post-processing, and the
    mirror keeps raylib's quirks on purpose, which a scene would inherit. What Gyre holds of its own (the app's lifecycle, a retained
    UI, tweens, transitions, the autopilot) is the jam's question: agents build the same game on helix-raylib and on HeliX, and if the
    framework's structure doesn't beat the familiar API, those parts become services or extras and Gyre's API is not kept for its
    own sake. The speed this order holds to was set on 2026-11-04 (docs/speed.md): a bunnymark that drew 50k sprites natively in 30.8
    ms a frame now draws them in 3.1 (raylib C 2.95), from three changes to helix-raylib's batch (nothing allocated per draw, typed
    records in place of anonymous structures, quads as four indexed vertices).

41. **raygui is `helix.raylib.Raygui`, raygui 4.5-dev's API and behavior as raylib 5.5 ships it, its file loads in `extras.Gui`.**
    raygui is raylib's own immediate-mode GUI, a header of its own (`raygui.h`), so it is a facade of its own, imported apart as
    `Raymath` and `Rlgl` are (`import helix.raylib.Raygui.*;`). `gen_raylib` generates it from two sections, `RGui` (state, style,
    icons, tooltips and the text drawing the controls share) and `RGuiControls`, with its constants from
    `vendor/raygui/raygui_api.json`, which raylib's parser makes from `raygui.h`. Its version is the one raylib 5.5 ships in its
    examples, 4.5-dev, its one oracle (24). raylib 6.2 ships raygui 5.1-dev, whose changes are redesigns rather than fixes the 4.5
    signatures can keep (`GuiMessageBox` and `GuiTextInputBox` take another parameter, `GuiSliderPro` goes, and `GuiToggleGroup`,
    `GuiColorPanel` and `TEXT_LINE_SPACING` are reworked), so none is taken. Moving to 5.1 is a version bump of raygui with raylib's.
    A pointer a control changes is a one-element array (`[false]`, `[0]`, `[0.5]`, text as `[text]`), as raylib's `int *` is
    elsewhere, and a struct it changes is changed in place. It draws through helix-raylib's calls and reads input through them, as
    raygui does through raylib's, so raylib's automation events drive it. raygui computes in floats, and Raygui rounds to floats where
    that places a pixel. Its state is the sections', so a program that never calls raygui links none of it (30). With every call
    linked it costs 23.3 KB gzip, its icons included. `GuiLoadStyle` and `GuiLoadIcons` read a file, so they refuse, naming
    `GuiLoadStyleAsync(fileName, ?done, ?failed)` and `GuiLoadIconsAsync(fileName, loadIconsName, loaded, ?failed)` in `extras.Gui`,
    raygui's module of async calls (38). A style's font line loads its font through `LoadFontExAsync`. `GuiLoadStyleFromMemory` is
    private in 4.5-dev, so it isn't in the API. raygui's quirks are kept, as raylib's are: the text boxes' shared cursor, Delete and
    Backspace removing the size of the last character typed, a style file's last line unread without a break after it, and
    `GuiLoadStyleDefault` unloading the font set before it. The parity suites `raygui`, `raygui_input` and `raygui_values` build
    raygui's C against raylib 5.5: GL matches pixel for pixel, SDL_GPU within 2 levels in faint blends, and the values to 2e-9.
    Rejected: raygui 5.1's API (agents know 4.x's, which raylib 5.5 ships), and taking its fixes piecemeal (they don't separate
    from its redesigns).

42. **raygui's controls can be skinned from images, in `extras.GuiSkins`, drawing through raygui's own controls.** raygui draws every
    control as flat boxes in its style's colors. Godot (StyleBoxTexture), Unity (GUIStyle) and Phaser (nine-slice) all draw controls
    from a game's art, so helix-raylib adds it (40), a feature of its own in a module of its own (38). A `GuiSkin` (`helix.raylib`'s, beside
    raylib's types) is a texture and a nine-patch for each of raygui's states, falling back to the normal one, and the pressed one to the
    focused. `GuiSetSkin(control, part, skin)` sets it for a part of a control: its base (the box), its fill (a slider bar's bar, a
    progress bar's progress, a check box's check), its handle (a slider's, a scroll bar's thumb) or its item (a list's rows). `DEFAULT`
    behaves as `GuiSetStyle(DEFAULT, ...)` does, setting every control, and its own base is the panels' body. `GuiSkinFromSheet` cuts a
    sheet of a control's states, down or across. The controls keep raygui's signatures and its text, so a skinned `GuiButton` is
    `GuiButton(bounds, text)`. raygui's box drawing goes through one hook, null until a skin is set, so a program setting none links
    none of it and draws exactly as raygui does (the raygui suites unchanged); `GuiSkinsTests` checks a skinned control draws the
    vertices `DrawTextureNPatch` draws. A trial (docs/trials/results/2026-11-04-gui-skins.md) of two Sonnet agents changed the API, not the
    prose: the type moved to where they looked, the sheet cutter and the panels' skin were added, and the parts were tabled.
    Rejected: a skinned variant of each control (`GuiSkinnedButton`), which doubles the API agents must learn, and a scoped
    `GuiWithSkin(..., () -> ...)`, which raygui's style has no counterpart of.

43. **helix-render's lighting is linked by what gives light, and lit by three.js's formulas.** Stage 2 builds `Lambert`, `Phong` and
    `MetallicRoughness` (clearcoat, sheen, specular and ior as glTF's extensions add them) as one shader over `lighting.glsl` and
    `material.glsl`. Lights are in three.js's units: decay 2 with glTF's range window, a spot's smoothstep between its cones, and a
    hemisphere light's sky and ground taken as diffuse light along the normal. Ambient light is three.js's `AmbientLight`, so π shows
    white. Each draw is lit by the 8 lights reaching its box most, a spot's cone judged toward the box and widened by its reach, so a
    spot aimed at a large mesh's edge isn't dropped. Making a light, setting ambient light, writing a lit shading, an emissive color or
    a light map, or compiling a shader that reads the lighting installs it (30). A program that does none of them carries none of it
    (the render ladder's 5-mesh grows 0.28 KB gzip for the hooks), and a lit material there is drawn as no light leaves it, black with
    its alpha kept, as three.js draws one with no lights. A mesh's points larger than a pixel are each vertex's square made in the vertex
    stage, its records one per GPU instance, so an instanced mesh is one GPU draw per copy, linked once a point size is set. One-pixel
    points stay one per index, as raylib draws them. The lit rung (6-lit) costs 9.4 KB gzip over 5-mesh, nearly all of it the shader,
    whose every shading SPIRV-Cross inlines. Pixel tests check each light kind and shading against three.js's formulas within 3/255 on
    GL, SDL_GPU and WebGL2. Rejected: linking the lighting from `Material3D`'s constructor, which every unlit program calls; a shader
    for each shading (a shading chosen as the program runs links them all anyway); large points from the mesh's records copied on the
    CPU.

44. **helix-raylib skins an animated model on the GPU, keeping raylib's API, and a program's own shader skins through an include.**
    raylib's `UpdateModelAnimation` moves every vertex on the CPU, and helix-raylib made two GPU buffers a mesh a call: natively the
    adapter's 256 buffers ran out at about three characters a frame, and in a page 200 characters cost some 80 ms. Now a call stores the
    pose, not the vertices: each skinned mesh keeps its bone matrices as they are then, and each draw writes them into the frame's one
    bone palette (a data texture, four texels a bone, uploaded once before the frame's passes) and is given its first bone, so one
    model posed and drawn many times in a frame, a game's crowd, draws each as it was asked for. raylib's default shader is drawn through
    its skinned twin, `shaders/unlit_skinned.vs`. A program's own vertex stage skins on the GPU by including
    `<helix/raylib/shaders/skinning.glsl>` (the bone inputs, the palette and `helixSkin()`), or as raylib's `skinning.vs` does, with
    `boneMatrices`; any other shader of its own is skinned on the CPU, as raylib's is, its buffers made once a frame. `animVertices`
    and `animNormals` are worked out on the CPU when first read after a call, so a program reading them (or wire and point mode) sees
    what raylib's do. What a shader declares is read from its reflection (its attributes, samplers and uniforms), never its text. The
    palette, the twin and the CPU path are linked by the first `UpdateModelAnimation` or `UpdateModelAnimationEx` (30): the size ladder's
    rungs without animation are unchanged but for 6-model (0.3 KB gzip, the allocation-free bone uniforms a loaded skeleton links), and
    7-skinned grows by the twin and the palette. The `crowd` parity suite draws one model in 240 poses in a frame against raylib's C,
    which skins on the CPU; the GPU's sums differ from it by float rounding alone. raylib's CPU skinning leaves tangents, and so does the
    twin. Rejected: generating a skinned twin of every vertex stage a program loads, by rewriting its GLSL (it rewrites the user's code);
    a buffer per draw (the platform's buffers run out); the bones in a uniform array (a block's 4 KiB on SDL_GPU's Vulkan holds 64).

45. **raylib's examples' lighting is built in, as `extras.Lights`, over a public include.** raylib leaves lighting to its examples:
    `rlights.h` and the `lighting.vs` and `lighting.fs` they load. A program wanting lit models had to ship those files, and an animated
    model under them was skinned on the CPU (44). `extras.Lights` (38) mirrors `rlights.h` (`Light`, `CreateLight`,
    `UpdateLightValues`, `MAX_LIGHTS`, `LIGHT_DIRECTIONAL`, `LIGHT_POINT`, its count of lights the program's, as rlights' is) and adds
    `LoadLightingShader()`, the example's shader built in, so the example runs unchanged but for its load. helix-raylib's four model
    shaders are short files in `helix/raylib/shaders/` over two public includes a program's own shader can use as well:
    `<helix/raylib/shaders/skinning.glsl>` and `<helix/raylib/shaders/lights.glsl>` (rlights' uniforms and `helixLight`, lighting.fs's
    math), each documented in its head comment; unlit (raylib's default), unlit skinned, lit and lit skinned. A twin is written every
    uniform its shader is (`Program.mirror`), so `SetShaderValue` on the lit shader reaches its skinned draws. The lit shader is linked
    by `LoadLightingShader`, the skinned ones by `UpdateModelAnimation`, and the lit skinned one with the lit one (`LoadLightingShader` sets it as its program's
    skinned twin), so a lit program that never animates carries it too: `@:ifFeature` could link it only when both are called, but a
    field marked so keeps its class whatever else uses it, so it linked the twin into every lit program all the same. The
    `lighting` parity suite draws the example's setup and greenman lit and posed, through the built-in shader and through a program's
    own over both includes, against raylib's C running the example's files and skinning on the CPU. Rejected: the lighting in `Raylib`
    (it isn't raylib's API, 38), and copies of the GLSL in each shader rather than the includes.

46. **helix-raylib keeps raylib's API and behaviour exactly, and its pixels as a default, not a rule.** The API is the value: an agent
    or a developer who knows raylib writes raylib and it compiles, with the names, parameters, conventions and quirks they expect. Where a
    target forces a change (a page can't block on a file, so `LoadTexture` can't be), the call is a compile error naming its
    replacement and where to import it from, and a raylib type named without its import gets a compiler note with the import line;
    additions live in `extras` and are reached the same way. Never a silent difference: a call that compiles, runs and does something
    other than raylib. Pixel exactness against raylib's C (the parity suites, byte for byte) is kept because it is a free oracle: every
    drawing path is checked without written expectations, and a regression anywhere shows at once. It is not what agents need, which is
    behaviour they can predict, so where exactness would block a real gain in speed or quality, the gain is taken, that suite loosened to
    a stated tolerance of a pixel, and the reason recorded here. The sprite runs (2026-11-05) kept exactness because it cost 8 bytes a
    record. Rejected: exactness as a rule binding GPU-side math, and a README listing the differences (a message from the compiler, not
    prose).

47. **What goes in: the libraries by the engine bar, an engine's extras only as doors onto them.** A feature enters a library
    (platform, services, helix-render) when two of Godot, Unity, Heaps, three.js and raylib have it and a game in the shape we aim at
    would use it; it is then built once, properly, whether or not a consumer asks yet. helix-raylib's API is raylib's, complete and
    exact, and nothing is added to it. An extra is a raylib-shaped call onto machinery a library already has, for a raylib user who
    would otherwise drop a layer: the async loads, GPU skinning's include, the lights, an instanced texture draw. An extra passes two
    questions, not one: a library has or needs the machinery by the engine bar, and a raylib user would reach for it in raylib's terms.
    Only the second true is a what-if and is refused; only the first is a library item with no extra yet. Lit sprites (Godot's Light2D
    with normal maps, Unity's 2D lights, Phaser's) are a library item by this rule. Rejected: judging extras by raylib's own set alone,
    which leaves the engine with raylib and the async loads; and machinery of its own in an extra.

48. **The WebGL2 adapter sets state once a change, keeps vertex arrays over static buffers, and gives each draw's uniform blocks their
    own buffers in turn.** Measured on the robots page at 200 (2026-11-05): over ANGLE's GL backend a frame took 19 ms against 10 over
    its Vulkan backend, in stalls of 400 to 1100 ms about once a second while the GPU process waited on the driver. The stall was the
    uniform upload: writing a buffer a draw in flight still reads makes the NVIDIA GL driver wait for that draw, a round trip a draw.
    ANGLE's Vulkan backend stages the write itself and never showed it; raylib, Heaps and Lime use plain uniforms and have no buffer to
    collide on. Uniform blocks stay, as the spec has them on every backend, and each binding point gets buffers taken in turn, a draw
    each, enough for three frames of the most draws a frame has made. The GL frame fell to 10.6 ms, Vulkan to 9.8. The state cache and
    the vertex arrays cut the GL calls a draw from 27 to 5 and gave Vulkan a quarter; over GL they moved nothing alone, which is how the
    upload was found. Rejected: one ring buffer a frame bound by range (Vulkan 4x slower, GL unchanged), rotating the skinning palette's
    textures (unchanged), and plain uniforms for small blocks (a second shader dialect).

49. **helix-render's shadows are biased in texels, in the shader, and linked only by a light casting.** Each map is a layer of one
    shadow map a `begin`, drawn by its own pass before the frame's others, its casters drawn depth alone by the color draw's vertex
    stage (skinned and instanced alike) and, for a cut-out material, a fragment stage that discards by `alphaCutoff`. The lit stage
    converts the bias where it reads: a texel's width in the world at the point comes from the map's matrix and size, the lookup moves
    off the surface along its normal by `normalOffset` texels (more where the light grazes) and toward the light by `bias` plus
    `slopeBias` times the slope, capped at 3, so the same settings hold for any map size, reach, or a spot's distance. The earlier C
    frameworks found that a bias in depth units (0.0015) lifted shadows off feet and lost thin parts, which is why the pipeline's depth
    bias goes unused. A directional light's cascades split `distance` by `cascadeSplit`, each a square around its slice's sphere,
    snapped to its texels, so edges hold still as the camera moves and turns. Only one vec4 holds cascade ends, so the first directional
    light following the camera picks by the view's depth and another picks the first map that holds the point. `shadowParams` packs the
    first map, the count, the kind and the radius into its x, as the uniform table leaves four floats for seven values; if a value's
    precision ever shows, the table widens to two vec4 a light. A spot's or a
    point's near plane is a fixed share of its far one, so the shader reads the fade's distance from the depth alone. `castsShadow` is a
    property whose setter installs the work, so a program casting nothing links none of it but the lit stage's shadow GLSL
    (`shadows.glsl`, included under `HELIX_RENDER_SHADOWS`, on unless the program is built with `-D helix_render_no_shadows`: 6.5 KB of
    text, a few hundred bytes compressed, kept in by default since a build chooses once and a game with lights usually wants it). Rejected: the pipeline's depth bias (depth
    units, the earlier frameworks' failure), a cube map for a point light (six layers of the one array keep one sampler), and a uniform
    more in the block (the agreed table is the spec).

50. **A page draws its canvas at the canvas's own size, logical by default, the device's ratio on request.** The page window sized its
    drawing buffer to the viewport times the device's pixel ratio whatever the canvas's box, so a 800 x 450 canvas on a phone drew
    1715 x 3197 pixels, 15 times its own, and the bunnymark took 59 ms a frame there against raylib wasm's 27 (found on the moto g
    over adb, 2026-11-05); at 800 x 450 it takes 19. Now the buffer is the canvas's CSS box (the viewport's where the page gives it
    none) times a ratio its options choose: 1 until `DomWindowAdapterOptions.highDpi`, then the device's, which `pixelRatio` reports so
    the services' screen lays out right. helix-raylib sets it from `FLAG_WINDOW_HIGHDPI` at `InitWindow`: without the flag a page looks
    as raylib's web build does, soft on a dense screen and cheap; with it the canvas is sharp at the ratio squared in pixels filled,
    as raylib's desktop build honours the flag. Rejected: the device's ratio by default (crisp, but three to four times the fill on
    every phone for every program, and not what raylib's page does), and a build define (the program decides at run time, as the API
    has it).

51. **A graphics handle carries its kind, so a handle of another kind is refused on every adapter.** The kind (1 buffer, 2 texture of
    any kind, 3 program, 4 pipeline) is in bits 28 to 30, bit 31 clear so a handle is a positive `Int`, and 0 is still no handle.
    `GraphicsHandle` in the adapters' shared code is the one place that says so: the WebGL2 adapter puts the kind above its counter,
    and `NativeGraphics` puts it above the C's number and takes it off before a call, so the C sees only numbers below 1 << 28
    (`HELIX_HANDLE_MASK`). Each call checks the kind before anything else and throws the message it throws for an unknown handle, the
    same on every adapter: a draw "Invalid draw" (its textures "Invalid draw texture"), a pipeline's program "Invalid pipeline shader",
    a dispose "Invalid buffer", "Invalid texture", "Invalid shader" or "Invalid pipeline". The index buffer is checked only for an
    indexed pipeline, as IGraphics says another ignores it, so `NativeGraphics` keeps which pipelines are indexed. Before, the native
    adapters' kinds each counted from the same slot and generation, so a mixed-up handle reached another kind's table and could be
    taken there. The SDL_GPU adapter now keeps a slot's generation's low 12 bits in a handle (16 before), so a stale handle is taken
    for a new one only after 4096 reuses of its slot. sokol's generation fills its id's top 16 bits, so the sokol adapter keeps its
    handles as the id's low 28 bits and each kind's whole ids by slot, to give a handle its id back. Rejected: the C packing the kind
    itself (the encoding in C and again in Haxe, which checks it to throw), and a map from handle to the C's number (a lookup for
    each handle a draw passes).

52. **helix-raylib is rebuilt on helix-render before helix-render's stages 4 to 7, not after.** 40 put the rebuild after every stage.
    The jam's entrants showed the cost of that order: a glTF's materials (metallic, roughness, flat base colors) are read and kept,
    and helix-raylib's lit path, raylib's examples' lighting.fs mirrored, can't show them, while helix-render's `Material3D` and
    `Shading3D` can. Anything lit, shadowed or material-aware written for helix-raylib on the platform now is written again when it
    moves onto helix-render, so the move comes first and those features arrive as doors onto helix-render's (47). 39's bar is
    unchanged: each size rung may grow by at most 1 to 2 KB gzip and `tools/compare/compare.py` must find the bunnymark, and now the
    robots contender too, no slower than docs/speed.md records, raylib C in the run; otherwise helix-raylib keeps its `Frame`.
    Stages 4 to 7 follow the rebuild, each then reaching helix-raylib's users through an extra at once. Rejected: a PBR shader of
    helix-raylib's own on the platform first (a second lit path, replaced by the move); and raylib's default shader lighting a glTF
    as authored (raylib's default is unlit, and pixel parity is the default oracle, 46).

53. **helix-raylib keeps its `Frame`, helix-render is set aside, and a shared layer waits for its second user.** 52's step one was
    built (branch `raylib-on-render`, unmerged): `Frame` recording into `Renderer`, sprites through a `SpriteRuns2D` that `Batch2D`
    shared, meshes still `Frame`'s own. It drew raylib's pixels and failed both gates, main and branch alternating with raylib C steady
    in the run: +7.1 to +7.5 KB gzip on every rung to 9 and +9.7 at the game rung against 39's 1 to 2 (`Renderer` +11 KB raw, the
    shader service's programs, pipelines and variants +12, `SpriteRuns2D` +7, with 5 leaving `Frame`; every draw through `Renderer`
    was estimated to recover 1.4 KB gzip, a floor near +5.5), and the bunnymark 6% slower at 200k sprites (4.98 to 5.31 ms, raylib C
    12.8), the robots 3%, the cause untraced. Step two would have added `Batch3D`'s 52.7 KB raw. The numbers say the move can't
    reach the bar: the recorded frame, values by handle and copy on write are helix-render's own design, and raylib's API keeps
    `Frame`'s rlgl shape, so a raylib program carries both. Read plainly, nothing outside helix-render links it (its users are its
    examples, tests and size rungs), and the one engine measured on it draws better on the platform directly. So helix-render stays
    on main as built through stage 3, its checks running, set aside until an engine needs it, and stages 4 to 7 come off the queue;
    the one bug the branch found, a `Texture2D.update` in the screen's pass running after the target passes begun after it, went to
    main. The rule taken: a layer shared between engines is extracted from the first engine once the second exists, as `Images` and
    `Matrix3D` were (17) and the shader service was (31), never designed ahead of both; helix-render was built from HeliX's batch
    before any engine ran on it. A retained-mode engine is tried on helix-raylib itself, whose path is the one measured fast and
    small: raylib's API already holds cameras, materials, instancing, skinning, render textures and shaders by location, the scene,
    transforms and sort are the engine's own, and what raylib lacks (lights past four, shadows, environment maps, a linear pipeline,
    stable handles) arrives as extras, whatever proves engine-neutral moving down later. The first is `LoadPbrShader`, on
    helix-raylib with helix-render's BRDF cribbed into `pbr.glsl` so no second BRDF is designed: four programs rather than flags (lit
    and unlit, each skinned), a missing normal map a flat texel, so the fragment stage has no branch, and the material's values
    written by a hook only the shader installs, so a program without it links none of it. Rejected: loosening 39's bar to merge step
    one; a flag per feature in the fragment stage (an uber-shader by increments); helix-services computing a glTF's missing tangents
    at load (1.3 KB gzip on every glTF program for what one shader reads, so it happens at the first draw under the PBR shader
    instead); and an unlit material drawn through raylib's default shader (it reads the base color factor as sRGB bytes, so an unlit
    material drew the wrong color).

54. **A program's shaders are compiled ahead of time and loaded as its other files are.** `LoadShader` and `LoadShaderFromMemory` were
    macros compiling raylib's GLSL into the program as it built, the one load that stayed synchronous; a shader the build didn't hold
    (fetched, a mod's) couldn't load, and compiling at run time was rejected in 31 (megabytes of compiler in a page). Shaders now take
    the textures' path (38): `CompileShaderFile(vsFileName, fsFileName, compiledShaderFileName)`, a `--macro` of the program's build or
    of an hxml of its own, writes the program in every dialect (GLSL ES, GLSL 410, SDL_GPU's) with its uniforms' initializers, so one
    file loads on every target; `LoadCompiledShaderAsync` loads it, and `LoadCompiledShaderFromData` makes one at once from its data
    in memory, as `LoadTextureFromImage` does from pixels. raylib's two calls refuse to compile, naming them. Each name that takes a
    compiled shader says so, as raylib's `LoadShader` takes GLSL files and a twin of the same name would take either. helix-raylib's
    own shaders (`LoadPbrShader`, the lighting and default programs) stay built in, as part of the library, and `-D
    helix-raylib-files` went with the macros, which alone read it. helix-services' `ShaderBuildOptions.everyTarget` compiles every
    dialect in a target's build, as a page and a native program share one files folder. Rejected: keeping `LoadShader` for a shader
    the build holds beside the files (two paths, the one taking constants alone); and `LoadShaderFromMemory` taking compiled bytes
    (raylib's name, another input).

55. **raylib's `Color` is a value, and its other structs copy with `copy`.** C copies a struct on assignment and Haxe shares an object,
    so `var c = RED; c.a = 128;`, raylib's way of fading a color, changed `RED` for the whole program, and a run-4 entrant asked whether a
    map's color was its own. `Color` is now an abstract over an `Int`, its four bytes packed: assigning one copies it, `c.a = 128`
    changes the variable or field `c` names, and no color is ever allocated. raygui's color picker and panel, which write through a
    `Color *`, take it in a one-element array, as its other controls take their pointers. The other value structs (`Vector2` to `Vector4`,
    `Rectangle`, `Matrix`, `Ray`, `BoundingBox`, `Camera2D`, `Camera3D`, `Transform`, `RayCollision`, `NPatchInfo`, `BoneInfo`) stay
    objects, as their floats don't pack, and gain `copy(?out)`, their descriptions saying assignment gives a reference. Handles and
    configs (`Texture2D`, `MaterialMap` and the rest) have no `copy`, as a field copy bypasses their counted references. Rejected: a
    read-only `ConstColor` for the named colors (Haxe infers `var c = RED` as read-only, so reassigning it with a `Color` fails, and an
    explicit `Color` type reopens the hole); a build macro copying on every assignment; and `Color.copy`, which a value has no use for.

56. **A light has a range and an intensity, and the PBR shader tone maps.** rlights' point light doesn't dim with distance and its
    shader clips at white, so four near-white lights clipped the robots' scene to white. `Light.range` and `Light.intensity` are
    helix-raylib's own: within its range a point light falls off with the square of the distance, faded to nothing at the range by glTF's
    `KHR_lights_punctual` window, and intensity multiplies the color of either kind of light. A range of 0, the default, is no falloff,
    and a light's intensity starts at 1 in every lit shader, so `LoadLightingShader` stays raylib's pixel for pixel and a shader whose
    lights a program sets by hand shines as before. One function, `helixLightStrength` in `lights.glsl`, applies them for both lit
    shaders. `LoadPbrShader` tone maps with Khronos PBR Neutral, always: colors in the usual range come out as authored, and brighter
    light rolls off toward white. Rejected: a falloff window alone (not physical, so a lit scene changes as the camera moves, and glTF's
    lights would need converting); and a switch for tone mapping, which a program's own fragment stage over `pbr.glsl` covers.
57. **On-screen sticks are a virtual gamepad.** This revises 13. A virtual gamepad implements `IGamepads` and stands in front of the
    platform's gamepads, in a slot. A game reads its sticks as it reads any gamepad's: `Gamepads.getAxis`, `Actions`, and in
    helix-raylib `GetGamepadAxisMovement`. The first touch plugs it in. A physical gamepad in its slot replaces it, and the next touch
    after that gamepad leaves plugs it in again. It has two sticks, left and right, each with a touch zone, a base placement (floating,
    following or fixed), a radius and a dead zone of 0.12. Bounds cut out of the zones keep a game's buttons free. In helix-raylib,
    `EnableVirtualGamepad` turns it on and the runtime draws it at `EndDrawing`. A finger holding a stick there is no longer the mouse,
    so a tap elsewhere still reaches raygui. Seven trials of the doc comments shaped it. Once core.md pointed to it, every entrant found
    it there. Rejected: a separate sticks service read through calls of its own (the game's gamepad code would ignore it); and reporting
    the axes without the gamepad being available (raylib's usual `IsGamepadAvailable` guard would skip them). On-screen buttons come
    next, as the gamepad's buttons.
58. **On-screen buttons are the virtual gamepad's buttons.** A `VirtualButton` is a circle read as one gamepad button. The buttons
    capture a finger landing on one of them until it lifts: a button is down while a finger the buttons captured is within its circle. A
    thumb slides from one button onto another. Fingers the buttons captured stay with the buttons, away from the sticks and the mouse. Buttons are drawn from the moment the virtual
    gamepad is enabled, on a device with touch, as is a fixed stick at rest: each has a place, where a floating stick has none until a
    finger lands. `Gamepads` reads every button's state each poll and treats a change since the last poll as a press or a release, which
    the events have already made for a physical gamepad. One trial of the doc comments found no guess about the buttons. Rejected: the
    virtual gamepad adding `GamepadButtonDown` and `GamepadButtonUp` to the events (the events are the adapters' record, and helix-raylib's
    replay would count them twice); held until the finger lifts (a thumb couldn't slide between buttons); and rectangles (the sticks are
    circles, and so are most games' touch buttons). A face button without a position takes its place in a diamond at the window's
    bottom-right corner, in the service beside the sticks' default zones; helix-raylib labels the face buttons A, B, X and Y. Sticks and buttons take images and a label font, and a program draws its own
    controls from `visible: false` and the sticks' read-backs (`GetVirtualStickBase`, `GetVirtualStickKnob`, `IsVirtualStickHeld`,
    `IsVirtualGamepadVisible`). Three trials shaped these: the third had to blank four colors to hide a stick, which `visible` replaced.
59. **Tilt is a stick of the virtual gamepad.** A stick with `tilt` reads the device's tilt in place of a finger, past the stick's dead
    zone, and a tilt-steered game reads it as any gamepad's stick. The ROADMAP's separate tilt gamepad would have wanted the same slot
    as the virtual gamepad, whose buttons a tilt game needs (gas, brake, fire). The game turns the tilt on itself (`EnableTiltAsync`), as
    helix-legacy's Tilt button did: a browser asks only at a tap, and the game hears a refusal and offers a finger stick. helix-raylib
    gains `GetTiltStatus` and `IsTiltCalibrating`, for "tap to allow tilt" and "hold steady", which helix-legacy's states gave a game.
    The platform's `TiltStatus` gains `Starting`, between the ask and the first reading: without it the status read Off there where no
    tap is asked, and WaitingForTap after the tap on iOS, so "tap to allow tilt" stayed up after the tap that allowed it. The tilt plugs
    the virtual gamepad in, as a touch does: a phone that asks no permission has no tap to wait for. The virtual gamepad reads the tilt
    only once a tilt function has made it, so a program without one links no tilt adapter. One trial of the doc comments found no
    guess about the tilt, and a review found the rest. Rejected: a `TiltGamepad` beside the virtual gamepad (two gamepads in
    one slot); asking for the tilt when the virtual gamepad is enabled (the game would never hear the answer); and a third stick (a
    gamepad has two, and its axes end there).
60. **helix-raylib is raylib 5.5's API and its redirects, nothing more.** This revises 38, 42, 45, 47's extras, 53's lit extras, and 56
    to 59 for helix-raylib. The API is raylib 5.5's, with raygui, raymath, rlgl and rlights (`helix.raylib.Rlights`, as
    raygui is `Raygui`). A redirect is a raylib call that can't keep its promise on every target: it refuses to compile on every
    target, and its message names the call that replaces it, in `helix.raylib.extras`. The async loads and writes, the window
    requests and the compiled shaders are those. The program never learns where it runs. A call no redirect reaches leaves the
    library: `extras.Device` (the safe area, run options, the device, the window's abilities, orientation and tilt),
    `extras.VirtualGamepad`, `extras.Debug`, `extras.GuiSkins`, `extras.Sprites`, `LoadModelFromModels`, `GetModelBoundingBoxPosed`,
    `LoadLightingShader` and `LoadPbrShader` with their shader includes, and `Material.unlit`. What they built on stays in the
    libraries below for any engine: helix-services' virtual sticks, buttons and tilt, helix-geometry's `Mesh3D.merge`. raylib 6.2's
    `UpdateModelAnimationEx` stays for now, for a trial of whether a blend is reached by a refusal of `UpdateModelAnimation`, a
    warning, or neither. The `emscripten_run_script` refusals say only "Not supported". Why: three Sonnet entrants wrote the Wardens
    spec in C on stock raylib 5.5 (2026-11-09), and everything they gated on `PLATFORM_WEB` was a redirect here or the page's work
    underneath (the URL's options, saves, fullscreen, taps shorter than a frame, the main loop), but for whether the screen is touched,
    which the first touch answers. Agents given helix-raylib's docs never reached for `LoadModelFromModels` unprompted, and two of the
    three C entrants merged their characters by hand. A raylib developer knows raylib's API and nothing else of ours, so what the
    compiler can't lead to isn't found. Rejected: moving the extras to a `helix-raylib-extras` (the same drift under another name).
61. **helix-raylib keeps opt-in extras beside raylib's API.** This revises 60. An agent writing from raylib's API never finds an extra,
    but a developer reading the README does, so an extra that saves a program real work comes back, in `helix.raylib.extras`, linked
    only by a program that calls it: `extras.Lighting` (`LoadLightingShader` and `LoadPbrShader`, with `lights.glsl`, `pbr.glsl` and
    `Material.unlit`), `extras.VirtualGamepad`, and `LoadModelFromModels` and `GetModelBoundingBoxPosed` in `extras.Models`. rlights
    stays raylib's: `Light` keeps rlights' fields alone, and a PBR light's range and intensity are its shader's uniforms, set as any
    is. The virtual gamepad's tilt stick doesn't come back, as nothing turns the tilt on without `extras.Device`. Why: every Wardens
    entrant (2026-11-10, C on stock raylib 5.5 and helix-raylib blind) wrote its own lit, skinned shader, its own touch stick and
    buttons, and most read the glTF's roughness themselves. Two of three earlier C entrants merged their characters' meshes. Still out:
    `extras.Device`, `extras.Debug`, `extras.GuiSkins`, `extras.Sprites`.
62. **`extras.Device` is back, opt-in.** This revises 61's "still out". A game on a phone asks what raylib has no call for: the part of
    the window a notch leaves, whether the device has touch or a mouse, holding the screen one way up, the tilt. `extras.Device`
    answers each on every target, linked only by a program that calls one, with the virtual gamepad's tilt stick. Its run options
    stay gone, as `Sys.args()` reads the command line on every target. `IsPlatformWeb` is known as the program builds, the same answer
    as `#if js`. The `emscripten_run_script` refusals name the Device call that answers what a C program asks the page.
63. **`extras.GuiSkins`, `extras.Debug` and `extras.Sprites` are back, opt-in.** This revises 61's "still out", as 62 did for
    `extras.Device`: raygui's controls drawn from images, a model's skeleton and posed bounds and the frame's cost drawn, and many
    copies of a sprite in one call, each linked only by a program that calls it. The frame stats' GPU memory is the platform's:
    `IGraphics.textureBytes` and `bufferBytes`, which each adapter adds up from what it made when asked. A count in helix-raylib
    instead needed a hook every program checks as its window opens (15 to 18 B gzip a rung); the platform's costs every program on
    every ladder about 30 B, what each adapter records as it makes a texture or render target, and was taken as the honest count, the
    adapter knowing its samples, depth and spares. One exception to "nothing until called": raygui's boxes are drawn through `RGui.box`,
    passing each control, part and state, so `GuiSetSkin` can replace `RGui.drawSkin`. A raygui program that sets no skin pays about
    212 B gzip for those 31 calls (a probe of 14 controls). Inlining `box` cost 363 B, and one packed key in place of the control and
    part made no difference. The size ladder's rungs 1 to 10 use no raygui and pay nothing.
64. **Every program names its company and product.** `-D helix-company` and `-D helix-product` are required, with no default, on every
    target; a build without either fails, saying what to add and what the names are for. They name where the program's saves and cache
    are kept, natively in the user's directories and in a page the browser's databases. The defaults ("DefaultCompany", and "Game" in a
    page or the executable's name natively) let every page on one site that sets neither share its saves, and a native program's saves
    move when its executable is renamed. Rejected: the page's path as a page's default
    product, which still differs between targets and moves with the page. The check is `ProgramName`'s, typed where an adapter reads a
    name, so a build that makes no system or SDL3 adapter (a library's tests) needs neither.
65. **A saved file has calls of its own: `LoadSavedFileTextAsync`, `LoadSavedFileDataAsync` and `SavedFileExistsAsync`.** Each reads
    only what `SaveFileText` or `SaveFileData` wrote, and never the program's own files. `LoadFileTextAsync` reads the saves and then the
    program's files, as raylib's one directory holds both, so a save not yet written was asked for as one of the program's files: in a
    page a request to the server, which the browser logs as a 404, on every first run. One entrant of the 2026-11-10 trial saw it and
    kept its save in the page's `localStorage`, a branch on the target. The refusals of `LoadFileText`, `LoadFileData` and `FileExists`
    name both calls, the saved one first ("For a saved file, one SaveFileText wrote, see ..."). A blind trial tests whether agents reach
    them from the refusal. Rejected: a flag on the plain calls, unreadable at the call site after two callbacks; a list of the program's
    files made at build time, which makes a program declare its files.

66. **Haxe's file calls are refused in a program's own code, on every target.** `sys.io.File`, `sys.FileSystem` and `sys.io.Process`
    don't compile in a program's classes, each refusal naming the raylib call to use, as `LoadFileText`'s does (`sys.io.File.getContent`
    names `LoadSavedFileTextAsync` and `LoadFileTextAsync`, `saveContent` names `SaveFileTextAsync`). helix's libraries and Haxe's
    standard library keep them natively. For JS the `sys` package is allowed, so a program naming it gets the refusal rather than Haxe's
    error naming the package and the target; the rest of the package is refused there as before. Why: two of six entrants in the
    2026-11-10 trials saved with `sys.io.File` natively and `localStorage` in the page, outside the saves, without calling raylib's save
    calls, so `SaveFileText`'s refusal never reached them. Natively the calls write beside the program, not where the saves are kept.
    `helix.py test` builds a program calling them for JS and natively and checks each refusal (`FileCalls`). Rejected: a brief telling
    agents to use raylib's file calls, which a developer never reads; a warning, which lets a save outside the saves build.

67. **`CompileShaderFile` only writes its file, and the shader refusals name its parameters.** It is a macro that writes the compiled
    shader to `compiledShaderFileName` and returns `Void`, and a call whose result is wanted as a value (passed to `LoadCompiledShaderFromData`, say) is refused at the program's line, naming
    `LoadCompiledShaderAsync` for the file it writes. `LoadShader`'s and `LoadShaderFromMemory`'s refusals give
    `CompileShaderFile(vsFileName, fsFileName, compiledShaderFileName)` with its types, as every other refusal gives the call it names.
    Why: in the 2026-11-10 trials the refusals named `CompileShaderFile` bare, and all three helix-raylib entrants of the evening run
    guessed its arguments from raylib's `LoadShader(vs, fs)`, two calling it with one and two arguments to have the compiler print its
    parameters. Two entrants across two runs passed its result, `null`, to `LoadCompiledShaderFromData`, which built and segfaulted at
    run time. `helix.py test` builds a program doing both for JS and natively and checks each refusal (`ShaderCalls`). Rejected: a
    sentence in the doc saying it returns nothing, which an entrant reading only the refusal never sees.

68. **A program reads the frame stats, over the last half second or a recording.** `extras.Debug` adds `GetFrameStats`, the last half
    second's, and `StartFrameStatsRecording` and `StopFrameStatsRecording`, a recording's, each returning a `FrameStats`: the frames,
    their rate, the mean, p95 and slowest frame times in seconds, the mean draw calls, triangles and state changes a frame, and the
    bytes held on the GPU and by the program. A frame runs from one `EndDrawing` to the next, and a recording's first frame starts at
    the `EndDrawing` after its start. `Start` and `Stop` follow raylib's `StartAutomationEventRecording` and
    `StopAutomationEventRecording`, as recording spans frames where `Begin` and `End` bracket one. Why: the frame stats were drawn
    only, so a game logging its frame time, or a scorer timing a trial's entrants alike, wrote its own timer. The Wardens spec asked
    each entrant for one, and each placed it differently. Other engines read them too (Unity's FrameTimingManager, Godot's
    Performance monitors). Tried first from their doc comments by two Sonnet agents (docs/trials/results/2026-11-10-frame-stats-recording.md).
    Rejected: times in milliseconds, which `GetFrameTime` doesn't use; an `IsFrameStatsRecording`, which raylib's own recordings
    don't have.

69. **raylib 6's calls are in `Raylib6`, apart from 5.5's.** `helix.raylib.Raylib6` holds the calls raylib 6.0 adds that helix-raylib
    has ahead of its move past 5.5, each in raylib 6.0's name, signature and behavior, imported apart (`import helix.raylib.Raylib6.*;`).
    `UpdateModelAnimationEx` moves there from `Raylib`: it first shipped in raylib 6.0 (2026-04-23; no 6.1 was tagged), and 6.0's and
    6.2's raylib.h give it the signature it has, `(model, animA, frameA, animB, frameB, blend)`. When `Raylib` becomes raylib 6's, its
    calls move into `Raylib` and the class goes, every caller with it. Why: `Raylib` is raylib 5.5's API and its redirects (60), and
    the one later call in it broke that. A developer finds `Raylib6` in the README and the API pages. Agents writing raylib 5.5 don't,
    and nothing sends them: a 5.5 program's own blend is correct, so there is nothing to refuse, and the raylib C entrants have no blend
    on stock 5.5 either. Rejected: `Future`, as Python's `__future__`, which reads as an async value in Haxe and JS beside the `...Async`
    calls; an extra, as extras hold what raylib has no call for.

70. **A build is Haxe's as shipped unless it asks for the portable `Sys`.** `-D helix-raylib-portable-sys` gives a page a `Sys`, the
    library's `_std/Sys.js.hx` (the program's options from the URL's query, the console and the clock), put on the class path for JS
    by `SysCalls` as Haxe's own `std/js/_std` is, and holds the program to what a page can answer on every target: Haxe's file calls
    (`sys.io.File`, `sys.FileSystem`), `sys.io.Process` and the `Sys` calls a page can't answer don't compile, each refusal naming the
    raylib call to use (66). Without it a native program has Haxe's own `sys`, as Haxe and raylib give a developer, who can save beside
    the program or run a tool, and in a page `Sys` is refused as Haxe refuses it. The Wardens trial's `build.hxml`, the tests, the page
    checks, the compare contenders and the frame stats example set the define, and the library's own code doesn't use `Sys` in a page.
    Why: 66 refused them in every program and added the shadow to every page through the library's `extraParams.hxml`, with no way
    out, so a level editor or a build tool that wants native files couldn't have them, where no other Haxe library or raylib itself
    takes the standard library away, and the library installed a `Sys` no program asked for. Rejected: the refusals by default with a
    define to leave them (a developer expects Haxe's `sys` to work natively); `Compiler.exclude`, which types the class and leaves it
    out of the output, so a call builds and fails at run time; `helix-raylib-portable`, which promises more than `sys` (`#if js`
    branches, the page reached directly, which `helix-raylib-host-warnings` warns of); names for the mechanism (`shadow-sys`) or with
    no object (`compat-sys`).

71. **A glTF material's roughness and metalness are the file's, with or without its image.** helix-raylib's glTF load sets
    `maps[MATERIAL_MAP_ROUGHNESS].value` and `maps[MATERIAL_MAP_METALNESS].value` from the material's `roughnessFactor` and
    `metallicFactor` (1 each when the file leaves them out) whenever it has a `pbrMetallicRoughness` block. raylib 5.5 and 6.2 set them
    only when the material also has a metallic-roughness image, and leave 0 otherwise, where glTF applies the factors either way. It is
    the one place helix-raylib's behavior departs from raylib's to correct it, not to fix a crash: the values are read, not invented, and
    a program that wanted raylib's 0 sets it. The materials_62 parity suite bars the difference on its "factors" material alone, and
    its harness checks the file's values. Why: every Wardens model sets the factors with no image, so every helix-raylib entrant got 0;
    two of 2026-11-11's read the glTF's JSON themselves for 0.69, and one hard-coded it. Rejected: adding a metallic-roughness image to
    the trial's models, which hides the bug from the trial and leaves it for every user's models; leaving raylib's 0 until raylib
    changes, as no raylib release does yet.

72. **A page waits where the program calls, and the program writes nothing for it.** It replaces 16's loop macro, and 21's
    refusals of the file calls. `EndDrawing`, `WaitTime`, the file calls (`LoadFileText`, `SaveFileText`, `FileExists`) and the
    clipboard's calls are macros. In a page each expands to a JavaScript `await`. Natively each blocks. A
    build macro (`helix.raylib.internal.Wait`, added by the library's `extraParams.hxml`) builds each of the program's functions that
    reaches one as an async function, and awaits each call of it. A function declared in a function waits too, when it is only ever
    called by its name. The program writes no mark and no `await`. The loop is in any function, a file call returns its value,
    and `WindowShouldClose` is raylib's.

    What can't wait is refused on every target, so a program that builds natively builds for a page. That is a waiting call in a
    function used as a value, in a constructor or a variable's initial value, in a function an interface declares, or in an override
    of a function that doesn't wait. Each refusal reads "Not supported in ...".

    The window and cursor requests (`ToggleFullscreen`, `SetWindowSize`, `DisableCursor`) ask and return at once, as raylib's page
    does. The window's reads report the window as it is. A wait for the cursor's lock would stop the frames until the next click.

    The asset loads (`LoadTexture`, `LoadModel`, `LoadSound`, `LoadFont`, `GuiLoadStyle`) stay refused, each naming its `...Async`
    call, as 21 has them. A program's loads one after another wait for each file in turn, where its `...Async` calls fetch them
    together: helix-raylib-blind.009 with its loads rewritten as waiting calls reached its title in 796 ms against 416 ms on a local
    server, and in 3720 ms against 801 ms at 40 ms a request (headless Chromium, six runs each). Fetching the program's files ahead
    was rejected, as it fetches files the program may never load. `TakeScreenshot`, `LoadImageFromScreen` and
    `LoadImageFromTexture` stay refused too, each naming its `...Async` call. Each reads a frame not drawn yet, which a call waiting
    for it would keep from being drawn.

    The async is the library's own, written where the program's expressions are. A page's source map stays on the program's lines (the
    sample's 126 segments, all on `Main`'s). A function calling one whose body isn't typed yet has both bodies in a page, the one run
    chosen as the page starts.

    Why: 16's loop macro took the loop in `main` alone, where a raylib program also loops in a loading screen or a menu, and a file
    call needed a callback.

    Measured: a page's frame in headless Chromium, 16.67 ms mean before and after (on the spike). A build of a Wardens entrant takes
    30 to 80 ms more, of 2.4 to 2.9 s, as each of the program's function bodies is typed twice. The same entrant with its loads
    rewritten as waiting calls built no slower.

    Rejected: marks the program writes (`@await`, the hxasync haxelib), on every function on the way to `EndDrawing`, natively too;
    Emscripten's Asyncify, which has no counterpart for Haxe's JavaScript.

73. **`TakeScreenshot` saves the screen as `LoadImageFromScreen` reads it (75), and returns once the file is written.** It replaces
    72's refusal of `TakeScreenshot` and 24's `TakeScreenshotAsync`, which is removed. It is a waiting call (72): in a page an `await`
    the program doesn't write, natively a call that blocks until the file is written, or in a page downloaded. Called while a frame is
    drawn, the screenshot is of the frame drawn so far. Called between frames, it is of the frame last shown, from the target the frames
    are kept in from the first screen read or screenshot on. The first call with nothing drawn on the screen yet (between frames, or
    before the frame clears or draws), with no frame kept to save, returns at once and saves the next frame as it ends, that frame's
    `EndDrawing` returning once the file is written. `CloseWindow` refuses such a screenshot with no `EndDrawing` called after it,
    logging "TakeScreenshot: <file>: Screenshot could not be saved: Screenshots are generated during EndDrawing()".

    Why: raylib's `TakeScreenshot` reads the screen when called, and a C program calls it mid-frame or after `EndDrawing`, saving
    what the screen holds then. With the frames kept (75), both are there to read: the frame drawn so far, or the frame last shown. Only
    a first call with nothing drawn and no frame kept has nothing to save, so it saves the next frame rather than a black one. Every
    entrant writing its own program met 72's refusal (the Wardens runs, the null font's six), and a screenshot waited for as a file call
    is waited for needs no callback, which raylib's `TakeScreenshot` never had.

    Tried: docs/trials/results/2026-11-14-take-screenshot.md, nine Sonnet entrants. The three with the pages called it as they give it. The
    three without called it after the last `EndDrawing`, as a C program does, read `CloseWindow`'s refusal and moved it. The three
    given a program calling it late did the same.

    Rejected: a page's `preserveDrawingBuffer` for the frame last shown, which every program would pay for. Drawing the last frame
    again when asked, as the frame keeps no draws once shown.

74. **raylib's loads are synchronous, and a page reads what the Assets extra ensured.** It revises 72's refused asset loads.
    `LoadTexture`, `LoadImage`, `LoadImageRaw`, `LoadImageAnim`, `LoadWave`, `LoadSound`, `LoadMusicStream`, `LoadFont`, `LoadFontEx`,
    `GuiLoadStyle`, `LoadModel`, `LoadModelAnimations`, `LoadMaterials` and `LoadCompiledShader` are raylib's again. Natively each
    reads and decodes its file during the call. In a page the browser reads its cache and decodes only asynchronously, so a load reads
    a file `EnsureAssetAsync` or `EnsureAssetsAsync` made local and decoded first, and a load of any other fails as raylib's load of a
    missing file does, logging "FILEIO: [path] Failed to load: not ensured. See EnsureAssetsAsync". The `...Async` loads stay.

    What an ensure decoded stays until `ReleaseAsset`, and every load of the file makes its own texture, sound, model or materials from
    it: a model's loads share its meshes' GPU buffers and textures, each counted (`Models.keep`), a sound's each copy the wave, an
    .mtl file's each make materials. Nothing counts the ensure's own data: a program releases a level's files when it leaves the level.
    The asset host is the option `asset_host`, then `SetAssetHost`, then `-D helix-raylib-asset-host`, then the default.

    Why: agents who know raylib write its loads, and met the refusals at their first compile. In the cost trial
    (docs/trials/results/2026-11-15-wardens-cost.md) the twelve entrants briefed with one line on the ensure each ensured every file with one
    `EnsureAssetsAsync` and met no "not ensured" in a run; natively the baseline's helix-raylib entrants (2026-11-15-wardens-baseline)
    used raylib's loads as written, at about raylib C's cost.

    Rejected: a load's first taking what was ensured, which left a second load of a sound or a model failing in a page and an image's
    pixels kept for the run; counting the ensure's data across loads and unloads, which gives raylib's unloads a side effect and keeps
    everything for a program that never unloads; fetching every file ahead, which fetches what the program may never load (72).
75. **The screen reads wait, as the file calls do, and read the frame as drawn so far.** It revises 72's "stay refused".
    `LoadImageFromTexture` and `LoadImageFromScreen` are waiting calls (72): in a page an `await` the program doesn't write, natively
    a call that blocks, each returning raylib's `Image`. `LoadImageFromTexture` draws the frame's render texture passes and texture
    updates recorded up to the call, then reads the texture back. `LoadImageFromScreen` draws the frame up to the call, its screen pass
    into a render target of the framebuffer's size, and reads the target back. The frame goes on in the target, whose color and depth
    `resumeTargetPass` keeps, and the frame's end copies the target to the screen through the default shader without blending. From
    the first read on, every frame draws into the target and is copied so, and a read between frames gives the frame last shown, as
    raylib's reads the back buffer with the last frame's pixels still in it. A first read between frames, before a frame was kept, may
    be black, as may one after the framebuffer's size changed, the target made again at it. A program that never reads draws on the
    screen as before. Both leave the draws waiting in rlgl's batch undrawn, as raylib reads the framebuffer
    without drawing its batch. The image is RGBA whatever the texture's format, as raylib's GLES build gives it. The `...Async` forms
    stay: `LoadImageFromTextureAsync` reads the texture as the frames before left it, `LoadImageFromScreenAsync` the frame as it ends.

    Why: raylib's programs read the screen part way through a frame (every parity reference saves its frame with `LoadImageFromScreen`
    before `EndDrawing`), and 72's reason for the refusal holds no longer. The frame's draws are recorded, and drawing those recorded so
    far is what rlgl does as it flushes. No trial, as it moves helix-raylib toward raylib (AGENTS.md).

    Checked: the render parity suite reads a texture drawn and updated in the frame, and the screen part way through its saved frame, a
    part of it drawn on top, its frames kept from then on. GL's frame matches raylib's in every pixel, and SDL_GPU's copy matches the
    cells it was cut from. The target is stored top row first, so GL draws into it flipped: stored bottom row first, unflipped, render's
    GL frame differed from raylib's by 72 pixels in its anisotropic cell. From the first read on, each frame costs one more draw, the
    copy, and the program a target of the framebuffer's size. A program calling neither read
    builds to the same JavaScript as before (the size ladder's rungs 1 to 7, byte for byte): what the reads do is in
    `helix.raylib.internal.Frame.FrameReads`, which only they reach, hooked into the frame's drawing at the first read.

    Rejected: drawing the screen's pass on the screen part way and beginning it again, as `beginFrame` clears the framebuffer and its
    depth, and in a page the canvas would show the frame half drawn while the read waits. A platform call resuming the screen's pass,
    which every adapter would need, where a render target owned by the layer above does it with the platform as it is. Drawing rlgl's
    batch before the read, which raylib doesn't. A read between frames giving the next frame, which has drawn nothing yet: a program
    saving its last frame after `EndDrawing`, as a C program can, would get black.
76. **A render target's depth can be a texture a shader samples after its pass.** `createRenderTarget` takes a `RenderTargetDepth`
    in place of a Bool: `None`, `Buffer` (a depth buffer its passes test against, as before) or `Texture`, whose handle
    `getRenderTargetDepth(target)` gives. A program reads it through a plain `sampler2D`, the depth 0 to 1 as GL's window depth has it
    in red, read nearest whatever the sampling's filter (WebGL2 filters no depth texture, and Vulkan needn't), its rows as the target's.
    It goes with its target: `disposeTexture` refuses it alone, and a draw into its target refuses it as it refuses the target. A target
    with a depth texture has one sample: `createRenderTarget` refuses `Texture` with any other count, 0 too, as SDL_GPU resolves no
    depth. sokol and SDL_GPU sample the depth image their passes draw into; WebGL2 attaches a `DEPTH_COMPONENT24` texture in place of
    its renderbuffer. helix-render's `TargetDepth.Texture` isn't built on it yet.

    Why: raylib's shadowmap example and three.js' `DepthTexture` sample a render target's depth; the shadow maps (a depth array read
    through a comparison sampler) can't stand in, as a program's shader declares a `sampler2D` and reads the depth itself. Its color stays
    a target's, so a pass into it is a target pass like any other and every pipeline draws into it unchanged.

    Rejected: a `createDepthTarget` of depth alone, which needs depth-only pipelines for every draw into it, as a shadow pass does; a
    multisampled target's depth resolved, which SDL_GPU can't and WebGL2 does only by a blit of every pass; linear filtering where a
    backend has it, which reads differently on each.
77. **Particles are an extra of emitters, a 3D one drawn on the GPU and a 2D one in the sprite batch, their settings plain fields.**
    `helix.raylib.extras.Particles` loads, updates, draws, bursts, prewarms, clears and unloads an `Emitter3D` and an `Emitter2D`, raylib's
    way: a function per action, `LoadEmitter3D` returning the emitter and `UnloadEmitter3D` freeing it. Their settings (`Emitter`, the
    two share) are public fields with their defaults, read where they're used and held to their ranges there, as the Lighting extra's
    light fields are (CONVENTIONS: a property clamps). A field read at a particle's birth (life, spawn, direction, speed, size variance,
    spin, palette, the pulse's phase) changes the particles born after it, and one read over a life (gravity, drag, wander, sizes,
    colors, the pulse, texture, blend mode) changes those alive. A new emitter gives off a small fountain of soft white dots that fade, so a program sees it work before it sets
    anything.

    A 3D emitter's particles are records written once at their birth, six texels each of a data texture, and the vertex stage works
    each out from its age (gravity, drag, wander, size and color over its life, the flipbook), one instanced draw of a quad an emitter
    (`Frame.quads`), its particles facing the camera and writing no depth. A 2D emitter's particles move on the CPU, and each is a quad
    `Frame.quad` writes, as `DrawTexturePro` does, so they join the sprite batch and its runs. Births take their trigonometry from
    `helix.math.Trig` and their random numbers from the emitter's `helix.math.Random`, started from its `seed` at its first birth after
    a load or a clear, so a seed gives the same particles on every target. `lit` lights a 3D emitter's particles by the scene's lights at
    each particle's place, through `Frame.lighting`, which only `CreateLight` sets, so the Lighting extra stays out of a program that makes
    no light. A lit emitter's `ambient`, a dim grey by default, is added to the lights' sum, as no shader of the program's sets an
    ambient for the particles: without it, a lit cloud away from every light drew black.

    Why: the Lanternholm port wrote its own particles (billboards moved on the CPU, about 200 lines), as a three.js program writes them
    too; raylib has none. Its API was agreed with the user as doc comments first (AGENTS.md: the spec is the authority).

    The trial (docs/trials/results/2026-11-16-particles.md, three blind Sonnet entrants, each meeting the task) changed the API where the entrants
    guessed otherwise. The spawn shapes are `Point`, `Box` and `Ellipsoid` in 3D and `Point`, `Rectangle` and `Ellipse` in 2D, every
    shape sized by `spawnHalfSize` (an ellipsoid's radii as a box's half sizes), so `spawnRadius` is gone; a half size of 0 flattens a
    shape, so a ring on the ground is an ellipsoid of height 0. `spawnShell` births on a shape's surface, spread by its area as it looks.
    `pulseRate` and `pulseDepth` beat each particle's alpha on a phase of its own. `velocity` is `direction`, its length ignored, and
    `speed`, as the entrants set a speed apart from where it points and `speedVariance` is a share of it. The size and color keys include
    their ends, `startSize`, `endSize`, `startColor` and `endColor` gone: the entrants wrote keys at 0 and 1 and expected them used.
    Keys out of order are read sorted. `minOrbit` and `maxOrbit` turn each particle's whole path around the emitter (in 3D the line
    along `direction` through where the emitter was at its birth), as Godot's and Unity's orbits do, so a particle born at the
    emitter and thrown outward spirals, as a cyclone or a tornado had no way to be made: spin turns a particle
    about its own centre, and nothing moved one around the emitter.
    `localSpace` moves every particle alive with the emitter, as Godot's local coordinates and Unity's local simulation space do,
    for an aura or a flame on something moving. Each emitter's `seed` is drawn at its load from raylib's random numbers, as Godot's
    and Unity's emitters are seeded at random unless fixed: two emitters left at one seed threw the same particles side by side, and
    `SetRandomSeed` repeats a whole program's.

    Rejected: an options struct passed to the load, which a program would rebuild to change one setting each frame (wind, a trail's
    color); setters, a method a setting, which the Lighting extra's light fields replaced for the same reason (`SetLightIntensity`
    and its kind are gone); one emitter type for 2D and 3D, whose units, motion and draw differ (pixels in a batch on the CPU, world units on the
    GPU), and which would leave half its fields meaning nothing in each, as CONVENTIONS names the two kinds apart.

78. **The lights of raylib's examples are part of the Lighting extra.** It revises 60's "with rlights". `CreateLight`,
    `UpdateLightValues`, `MAX_LIGHTS`, `LIGHT_DIRECTIONAL` and `LIGHT_POINT` are `helix.raylib.extras.Lighting`'s, and `Light` is
    `helix.raylib.extras.Light`. `helix.raylib.Rlights` is gone. What `rlights.h` has keeps its names and fields, so a raylib example
    including it ports with one import, `import helix.raylib.extras.Lighting.*;`.

    Why: `rlights.h` isn't raylib's. A C program copies it from the examples beside its source. In the example headers trial
    (docs/trials/results/2026-11-16-example-headers.md), three agents writing a lit scene read the lighting example including it and none reached
    for `Rlights`: each wrote its own uniforms, two calling it "a C helper". None looked for `reasings.h` either, so it gets no class: its
    curves are `helix.math.Interpolate`'s.

79. **One set of maths: raymath forwards to helix-math, and matches raylib on ordinary input.** It revises 46's "behaviour exactly".
    helix-raylib's `Vector2`, `Vector3`, `Vector4` and `Quaternion` are helix-math's types, and its `Matrix` is helix-math's
    `Matrix4` under raylib's names (`m0` to `m15`, a constructor taking the 16 numbers by rows), so a value passes between raymath,
    an extra and a library without a copy. Each of raymath's scalar, vector, quaternion and matrix functions is a forward to
    helix-math's member (`Vector3Lerp` to `Vector3.lerp`, `QuaternionSlerp` to `Quaternion.slerp`, `Clamp` to `Interpolate.clamp`,
    `MatrixMultiply` to `Matrix4.compose`, `MatrixDecompose` to `Matrix4.decompose`), which takes an out. raymath keeps a body only
    for what no maths library has: C's float arrays (`Vector3ToFloatV`, `MatrixToFloatV`), a number added to every component
    (`AddValue`, `SubtractValue`), a quaternion taken as four plain numbers (`QuaternionAdd`, `Scale`, `Lerp`, `Transform`),
    `Vector2LineAngle` and `Vector2Transform`. `MatrixRotateZYX` is `Quaternion.fromEuler`'s rotation as a matrix, and
    `MatrixRotateXYZ` the same turns in the other order. Where a program hands helix-raylib a matrix helix-raylib keeps, or is
    handed one of helix-raylib's own (`rlSetMatrixProjection`, `rlGetMatrixModelview`, `SetShaderValueMatrix`), the matrix is
    copied, as C copies a struct.

    On ordinary input a function answers as raylib's C does, to 1e-6 (the raymath parity suites). On degenerate input it gives
    helix-math's answer: bounds in the wrong order are swapped (`Clamp`, `Vector3Clamp`, `Vector3ClampValue`), a quaternion of length
    0 normalizes to the identity, a function taking a rotation takes a quaternion of length 1 (`QuaternionInvert`, `QuaternionToEuler`,
    `QuaternionToAxisAngle`, `Vector3RotateByQuaternion`), `QuaternionToAxisAngle`'s angle is at most half a turn, `QuaternionToEuler`
    at a yaw of a quarter turn puts the whole turn in the pitch, `QuaternionNlerp` goes the short way round, `QuaternionSlerp` follows
    the arc between rotations near each other, where raylib's takes the straight line, and `QuaternionFromVector3ToVector3` gives the
    identity for a direction of length 0. `MatrixInvert` gives a matrix of NaN and `Vector3Unproject` a point of NaN where there is
    no inverse. `MatrixDecompose` of a matrix that shears gives the nearest rotation. A matrix that mirrors is ordinary input:
    `Matrix4.decompose` mirrors it along x alone, and `MatrixDecompose` turns that into raylib's answer, a scale less than 0 along
    each axis. The suites' cases are kept to ordinary input, and compare two rotations as rotations. A `Vector4` is not a
    `Quaternion`, as it is in C. The model animations choose between two rotations as raylib's `QuaternionSlerp` does, so a pose
    matches raylib's C to 3e-6 and a blend of near rotations takes no trigonometry.

    Why: an extra used helix-math and a program raymath, so a program carried two sets of maths, and two types for one vector. The
    aim is an API that is well known, not a port of raylib: an agent writing `Vector3Lerp` gets what it expects, and nothing it writes
    depends on what raylib does with a quaternion of length 0.

    Cost: a forward is inlined, so a raymath call is helix-math's call. Timed against raylib's own bodies on Node and in hxcpp, the
    `Vector3` functions are level on both. A function taking an angle costs more, as `Trig` gives the same bits on every target and
    the C library's and V8's functions don't: on Node a `Trig` sine or cosine takes about 8.5 ns against 6, an arc sine or cosine
    about 9 against 4 and `atan2` about 16 against 7. Natively a `Trig` sine or cosine takes about 5 ns against 5.5, an arc sine or
    cosine about 4.5 against 4 and `atan2` 8 against 9. A helix-math function taking both the cosine and the sine of an angle (a
    vector's `rotate`, `Quaternion.fromAxisAngle` and `fromEuler`, a matrix's rotation, `Transform2D`) gets the two from one
    reduction and keeps them in locals: a vector filled with the two made V8 build the vectors of a loop around the call on the
    heap, about 7 ns a turn. `Vector2Rotate` is level natively and quicker on Node. `QuaternionSlerp` takes under half the time
    natively and about a quarter on Node: its angle's sine is a square root, and its arc cosine and two sines go without the checks
    and the reduction that an angle from 0 to pi/2 doesn't need. hxcpp builds a class in place only while none of its instance
    methods names another class, `Math` included, and a vector built by a call costs about 2 ns more. helix-math's vectors keep to
    that, reaching `Math`, `Trig` and `Interpolate` through statics of their own (`helix.py test --native` checks the generated
    C++). `Quaternion` can't, as its methods return a `Vector3`.

    A `Matrix4` keeps its 16 numbers where each target reads them fastest: 16 fields on hxcpp, which makes them one object where
    an array is three, and an array on JavaScript, which V8 makes and reads faster than an object of 16 fields. `Matrix4Storage`
    holds them, a hidden base in a file named for its target (`Matrix4Storage.cpp.hx` beside `Matrix4Storage.hx`), the one place
    helix-math differs by target. `Matrix4` is written once over the storage. A program reads the numbers as `m0` to `m15` and
    copies them with `toArray` and `fromArray`. The storage has no constructor, as hxcpp calls a base's constructor for each new
    matrix, about 1 ns. Timed on each storage (a pinned core, each result kept, the best of three runs), a function returning a
    new matrix takes 7 to 20 ns less with the fields in hxcpp and 4 to 19 ns less with the array on Node. On a phone (a moto g
    power) the fields take 75 to 340 ns less natively, and the array 4 to 76 ns less in Chrome.

    Timed the same way against raymath's own bodies, most matrix functions cost less on both targets: `MatrixMultiply` 20 ns
    against 133 natively and 32 against 87 on Node, `MatrixInvert` 25 against 29 and 34 against 45, `MatrixAdd` 16 against 21 and
    17 against 34, `Vector3Transform` 8 against 42 and 9 against 20. Four cost more on a target. `MatrixRotateZYX` (`Matrix4.fromEuler`) takes
    32 against 34 natively and 39 against 33 on Node, where `Trig`'s cosine and sine take 4 ns an angle more than V8's.
    `MatrixToFloatV` takes 23 against 21 and 14 against 11, and `QuaternionFromMatrix` 10.2 against 9.8 and 13 against 11.6.
    `MatrixDecompose` of a matrix that shears takes the polar decomposition: 312 against 174 natively, 277 against 172 on Node. A
    matrix that doesn't shear takes 31 against 176 and 38 against 172.

    Rejected: raymath's own bodies beside helix-math's, the duplicate this ends; one storage for a `Matrix4` on every target, which
    costs hxcpp or JavaScript the difference above; helix-raylib's own vector and matrix types converted at each call into a
    library, which costs a copy a call; raylib's answer on degenerate input kept by a second body for each such function; the
    animation suites loosened to helix-math's slerp, which moved a pose by up to 7e-4 and 425 pixels of the skinning suite.

80. **A define makes `Trig` the standard library's.** With `-D helix-math-standard-trig` each of `Trig`'s functions is `Math`'s, and
    so are the cosines and sines helix-math's rotations take. It is off by default, and nothing in helix sets it. The library
    registers it (its `extraParams.hxml`), so `haxe --help-user-defines` lists it for every build on helix-math.

    Why: `Trig` gives the same bits on every target, which costs a program in a browser a few nanoseconds an angle (79). A program
    that needs no two targets to agree can take the browser's own functions instead, and that choice is the program's.

81. **Tweens are a library of their own, helix-tweens.** `libs/tweens`, on helix-math alone. A tween moves one typed value along an
    easing curve over time: `FloatTween`, `Vector2Tween`, `Vector3Tween`, `Vector4Tween`, `QuaternionTween` and `ColorTween`, and
    `Vector2CurveTween` and `Vector3CurveTween`, which move a point along a `Curve` by distance. Each has a delay, repeats, a yoyo,
    a speed and callbacks, and is paused, reversed, sought, restarted, finished and cancelled. A `TweenSequence` places tweens,
    waits and calls in time, and holds sequences. A `Tweens` steps a set of them. The program steps a tween, a sequence or a set itself.

    The easing curves are helix-math's. A tween takes an `Ease`: `Ease.outCubic` and the rest of `Interpolate`'s thirty, each an
    object with a typed method, `Ease.linear`, and `Ease.of` for a function of the program's own. Stepping a tween then allocates
    nothing on hxcpp: 0 bytes of heap growth over a million steps of each kind, collection off. A curve from `Ease.of` allocates
    there on each step. In a page stepping makes no object, and V8 boxes a number or two a step whatever the curve.

    A tween's state is a function of its time. Stepping to a time and seeking to it give the same value, forwards and backwards,
    which the tests check for sequences with repeats and a yoyo. A sequence calls back in the order its tweens and calls are
    placed, so in one long step a tween's `onComplete` can come before a call placed within its span.

    helix-raylib has them as the package `helix.raylib.extras.tweens`: an alias for each type, and a `ColorTween` of its own
    over the library's, taking and giving raylib's `Color`.

    Why: raylib has easing curves (`reasings.h`) and nothing that plays them, and each entrant of the example headers trial wrote
    its own. A tween holds state, calls back and runs a timeline, which is more than helix-math's functions, and every engine
    above wants one. A library on helix-math alone serves helix-raylib now and the next engine after it.

    Rejected: tweens as an extra of helix-raylib alone, written again for the next engine; tweens within helix-math; a tween of
    an object's properties by name (GSAP's `to(obj, {x: 100})`), found by reflection at run time; one `Tween.to` overloaded by
    type, as a color is an `Int` and can't be told from a number; a ticker the tweens join by themselves, as a program
    constructs and steps what it uses; an easing curve as a function value (`Float->Float`), as hxcpp boxes the number given to a
    function value and the number returned, two allocations for each tween each step (27.7 ns a call against 10); an enum of the
    curves the library switches on, which allocates nothing and links all thirty curves into every program that makes a tween
    (3.7 KB gzip in a page built for one curve, against 0.4).

82. **A tween takes more legs itself.** Each kind of tween that moves a value has `append(to, duration, ?ease)` and
    `appendDelay(seconds)`: the value moves on from where the tween ended before to another end, or waits there. The tween's
    `duration` is every leg and wait together, so the tween has one `value` through all of them, and repeats, plays back and
    forth, reverses and seeks as one play. `from`, `to` and `ease` stay the first leg's, and settable. A leg added by `append`
    is set when added. `amount` is the current leg's, and 0 during a wait. A tween placed in a sequence refuses both, as the
    sequence took the tween's time when placed. helix-raylib's `ColorTween` appends raylib's `Color`. Stepping a tween of
    several legs allocates nothing on hxcpp: 0 bytes of heap growth over a million steps of each kind, collection off.

    Why: each entrant of the lighting and tweens trial moved one ball there and back with two tweens in a `TweenSequence`, and
    each guessed. One read whichever of two `FloatTween`s had started, and two gave two `Vector3Tween`s one `out`. A sequence
    places tweens that are each a part of their own. One value through several moves is one tween.

    Rejected: a tween's `append` taking another tween, which is a second `TweenSequence` under another name and brings the
    same guesses (a jump where the second doesn't start at the first's end, which `out` is written, kinds that can't follow each
    other); a `value` on `TweenSequence`, which holds tweens of any kind and has no one type to give.

83. **helix-math and helix-geometry carry what other engines' maths libraries carry.** `MathTools` holds the helpers on a plain
    number, as Haxe's `StringTools` holds a string's: `clamp`, `wrap`, `snap`, `sign`, `pingPong`, `toRadians`, `toDegrees`, the
    `Int` `min`, `max` and `abs`, and the powers of two. `Interpolate` keeps what moves a value toward another. A turn by at
    most a step is `rotateToward`, beside `moveToward`, on an angle, a `Quaternion`, a `Transform2D` and a `Transform3D`. Three
    turns are made in any of six orders, named by `EulerOrder`. `Color` reads and makes a color by hue, saturation and lightness
    and in linear light. `Random` gives a bell-shaped number, a point in or on a circle or a sphere, a direction in a cone and a
    rotation. `Spring` eases a value to a target that may move. `Noise` gives Perlin, simplex, cellular and fractal noise.
    helix-geometry holds every shape: `Plane` and `Sphere` are new there, `Aabb2D` and `Aabb3D` move there from helix-math, and
    `Geometry3D` holds the nearest points on a segment and a triangle. A shape's test takes a point as plain numbers and another
    shape as an object: `Ray3D.intersectSphere(sphere)`, `Aabb3D.intersectsSphere(sphere)`, `Frustum.intersectsSphere(sphere)`,
    `Ray3D.intersectPlane(plane)`. The layers above call these where they wrote the same thing: helix-render and helix-services
    decode and encode sRGB with `Color.srgbToLinear` and `Color.linearToSrgb`.

    `Image.perlinNoise` keeps its own noise, rounded to 32 bits at each step as stb_perlin's is in raylib's
    `GenImagePerlinNoise`. `Noise.fractal` in doubles gives 22 other pixels of 3,086,352 over ten images, each by 1 of 255.

    Why: the libraries are judged by what another engine would find in Unity's, Godot's, three.js's or glm's maths. Each of
    these is in one of them or more, and a program without them writes them again. `Noise`, `Random`'s samplers and `Trig` give
    the same bits in a page and natively, which a simulation shared between the two needs.

    Rejected: `rotateTo` and `moveTo`, as the step may fall short of the target; a `Scalar` class for the helpers, as an `Int`'s
    `sign` and a power of two aren't scalars' alone; a sphere and a plane as loose numbers in each test, which every caller
    unpacks and no test can hand on; `Plane` and `Sphere` in helix-math beside the boxes, which splits the shapes between two
    libraries and leaves a reader asking which library a sphere is in; a point as a `Vector3` in the shapes' tests, where every
    test before took plain numbers; `Image.perlinNoise` forwarding to `Noise.fractal`, for the 22 pixels.

84. **`gl_FragCoord.y` counts from the bottom row of the image drawn in every pass, and `dFdy` is the change toward the image's
    top.** GLSL defines both so. The shader compiler wraps a fragment stage that reads `gl_FragCoord` or `dFdy`. The wrap adds a loose
    `uniform vec2 helix_fragCoordY`, gathered into `helix_uniforms`. The stage reads `gl_FragCoord` through a copy whose y is
    `y * helix_fragCoordY.x + helix_fragCoordY.y`, and its `dFdy` is multiplied by `helix_fragCoordY.x`. Each adapter writes the vec2 at
    every draw, in its own copy of the block: (-1, the pass's height) in a pass whose graphics API counts rows from the image's top, and
    (1, 0) in any other pass. GL and WebGL2 count from the image's top in a flipped pass, and SDL_GPU in a pass that isn't flipped. A
    fragment stage that reads neither `gl_FragCoord` nor `dFdy` is compiled unchanged. helix-raylib's `GetShaderLocation` answers -1 for
    `helix_fragCoordY`, as for `helix_clipScale`.

    Why: a graphics API counts `gl_FragCoord.y` from the first row it stores, so the row a shader read changed with the adapter and
    with the target. Measured on a GPU before the change, the C implementation of raylib counted from the bottom everywhere.
    helix-raylib counted from the top in the frame of a screen read (75) on GL and in a page, and on the screen in every frame on
    SDL_GPU. An entrant of the Lanternholm trial flipped a sky by hand (docs/trials/results/2026-11-19-lanternholm.md), and six of raylib 5.5's
    example shaders read `gl_FragCoord`.

    What it costs: a page is about 0.2 KB larger gzipped for the WebGL2 adapter's write, and a wrapped fragment stage about 270
    bytes of text longer. A program whose fragment stage reads `gl_FragCoord` or `dFdy` has a `helix_uniforms` block whether or not
    it declares loose uniforms, and a draw passes the block's bytes. With all four of a stage's block slots taken the program is
    refused.

    Rejected: turning the y in helix-raylib's screen read alone, which leaves SDL_GPU's screen and the other libraries' programs as
    they were; fields on `PipelineDesc` naming the uniform, as `flip` has, when the compiler adds the uniform and the reflection
    says where it is; wrapping `dFdyFine` and `dFdyCoarse`, which GLSL ES 300 lacks, so no program compiles with them.

85. **`TakeScreenshot`, `LoadImageFromScreen` and `LoadImageFromTexture` draw rlgl's batch before they read.** It revises 75's
    "Both leave the draws waiting in rlgl's batch undrawn". The image holds every draw made before the call, a render texture's read
    inside `BeginTextureMode` as the screen's. A frame whose draws all wait in the batch is a frame to save, so a first
    `TakeScreenshot` there saves it (73). raylib's reads leave the batch undrawn.

    Why: `CloseWindow`'s refusal (73) moves a program's `TakeScreenshot` from after its last `EndDrawing`, where raylib's holds the
    whole frame, to before it, where the frame's 2D draws still wait in the batch. All three entrants of the Lanternholm trial were
    moved so, and saved screenshots without their controls (docs/trials/results/2026-11-19-lanternholm.md). A frame of 2D draws alone saved its
    clear and no more.

    A render texture's read follows the screen's, so one rule says what a read's image holds.

    What it costs: the frame of a read makes one more draw where draws waited. A program whose read part way through a frame left
    out its batched draws in raylib gains them here. The parity references draw the batch before each read, so none changes.

    Rejected: wording in the refusal naming `rlDrawRenderBatchActive`, which every program moved by the refusal would have to act
    on. Keeping the last frame so the first call works after `EndDrawing`, as 73 rejected.

86. **A program's assets come from a list of hosts, asked in order.** It revises 74's "The asset host is the option `asset_host`".
    `SetAssetHosts` and `GetAssetHosts` replace `SetAssetHost` and `GetAssetHost`, and the option, the environment variable and the
    define are `asset_hosts`, HELIX_ASSET_HOSTS and `-D helix-raylib-asset-hosts`, each a list separated by commas. A host is a URL
    or a directory. A URL's files are fetched and stored in the program's cache. Natively a directory's files are read in place, and
    in a page a directory is fetched from the page's server. A directory before a URL overrides its files, as a mod does. Natively a
    directory after a URL is the URL's shipped files, compared by the manifests (`ManifestCache`), so only a changed file is
    downloaded. `ListAssetCacheAsync` and `ClearAssetCacheAsync` list and empty the cache of every URL host, whatever the hosts in
    use.

    One `Assets` serves the run. Setting the hosts sets its sources (`Assets.setSources`), so the sounds, the fonts, the images and
    the models made over it read the new hosts. A call in flight is answered by the sources it was made over. `SetAssetHosts`
    releases every file in memory, the ensured ones and the ones a load brought in, so a load after the call reads the new hosts.

    Every URL host's copies are in one file system, natively `assets` under the cache directory. Each server's directory records
    its URL beside its copies, written with each copy, so `KeptCopies` lists and empties the cache without a server source.

    Why: one host can't serve a mod over a game, or a game whose shipped files a server updates. A list in order says both, and
    says which file wins. The single host's setter made the assets again, which left the sounds and the fonts on the old ones,
    lost the files handed in and dropped, and waited for ever at close on a save in flight.

    What it costs: one small write with each copy stored, for the server's URL. Natively the cache's listing shows the manifests a
    `ManifestCache` stored. A page with a directory before a URL asks the directory's server first and logs a 404 for each file
    found only at the URL.

    Rejected: one host with an overlay directory, which names two kinds of place for one idea. Making the assets again at each
    change, for the reasons above. A pack of the shipped files in a page, deferred (ROADMAP).

87. **helix-jolt is Jolt Physics with JoltPhysics.js's API, through a C ABI of numbers.** The first C library a program brings through
    the C ABI (GOALS 5) is Jolt 5.7, not Box2D as the roadmap ordered: a 3D game wants it first, and it is the harder of the two to
    carry. Its API is JoltPhysics.js's, Jolt's own JavaScript binding, in Jolt's C++ names (`JoltInterface`, `BodyInterface`,
    `BodyCreationSettings`, `mFriction`, the constants on `Jolt`), as helix-raylib's is raylib's (24), so `check_names` leaves it
    unjudged. It changes what Haxe changes: values are Haxe objects needing no `Jolt.destroy`, every value-returning call accepts an
    optional out, and its extras read in bulk (`GetPositionsAndRotations`, `GetWorldTransforms`, `MeshShapeSettings.sFromBuffers`)
    and record a step's contacts to read after it (`ContactEventQueue`). The API was tried by nine blind entrants in three rounds
    (docs/trials/results/2026-11-21-jolt-api.md).

    Underneath, Jolt is vendored unchanged (`tools/gen_jolt.py`), and a flat C file of its own (`internal/hj*.cpp`, `hj.h`) passes
    numbers alone: a call's small values through two shared areas of 64 floats and 64 ints, its arrays through a bulk buffer that
    grows, shapes and constraints as handles, bodies as their ids. So one Haxe extern serves both targets: natively the C is compiled
    into the program by hxcpp, and in a page the same names are the exports of `jolt.wasm`, a standalone Emscripten module the library
    ships (no JavaScript of Emscripten's), which `Jolt.loadAsync` fetches. Both are built cross-platform deterministic with the same
    defines, and the test checks the same steps make the same bits in Node and natively.

    Why: numbers alone cross a WebAssembly boundary and a C++ call alike, with no binding generator. A body by id needs no object
    per body on either side. The bulk reads keep a frame's crossing to one copy, as the physics study measured (10 to 30 ns a body).

    What it costs: a program on helix-jolt builds without hxcpp's `-std=c++11` (`extraParams.hxml`'s `-D HXCPP_NO_CPP11`), as Jolt is
    C++17 and hxcpp's own flag follows a library's. On macOS hxcpp's toolchain then links libstdc++, which macOS no longer has, so
    `internal.Toolchain` defines `HXCPP_GCC` there, whose one effect on a macOS build is keeping libc++. The same toolchain then targets macOS 10.6, which has no thread-local storage for hxcpp's threads, so `Toolchain` sets
    `MACOSX_DEPLOYMENT_TARGET` to 10.15, Jolt's oldest, unless the environment sets it. The module is 897 KB, 267 KB gzipped. It needs a 1 MB stack, as Jolt's step
    overflows Emscripten's default of 64 KB.

    Rejected: Jolt's C++ API with its allocator and job system passed in, which is more setup in every program. A helix-shaped API,
    which nobody already knows. JoltPhysics.js's module itself, whose objects live in the module and are freed by hand. A module per
    feature, deferred while one module serves.

88. **helix-box2d is Box2D 3.2 under its C names.** Its API is Box2D's own C API: `b2CreateWorld`, `b2DefaultBodyDef`,
    `b2Body_GetPosition`, the ids and the defs, Box2D's fields and enum values, through `import helix.box2d.Box2D.*`, as helix-raylib's
    is raylib's (24), so `check_names` leaves it unjudged. Haxe changes three things. A type's name takes a capital first letter
    (`B2BodyDef`), as Haxe refuses a type named in lower case. A struct passed by value is a Haxe object, and a function returning one
    accepts an optional out. A C pointer and its count are an `Array` and an `Int`, a `float *` out value is a one-element array, user
    data is `Dynamic`, and a callback is a Haxe function. It holds all of Box2D but what 3.2 calls experimental (the mover and pogo
    joints, recording and replay) and the parts a program doesn't call (the dynamic tree, the
    allocator, assert and task hooks), and it keeps snapshots, the state hash and the kinematic character mover (`b2World_CastMover`, `b2World_CollideMover`,
    `b2SolvePlanes`, `b2ClipVector`), which 3.2 doesn't call experimental.

    Underneath, it is built as helix-jolt is (87): Box2D vendored unchanged (`tools/gen_box2d.py`), and a C function of numbers alone
    for each of Box2D's, compiled into a native program by hxcpp and into `box2d.wasm`, one Haxe extern over both. Unlike Jolt's, the
    calls are generated, C and Haxe both, from Box2D's own description of its API (`api/box2d_api.json`): ids, vectors and numbers
    pass as arguments, and structs, arrays and strings as 32-bit words through one buffer that grows. A callback reaches Haxe through
    a trampoline, an import of the module in a page and a function pointer natively, its functions held in a slot whose number crosses
    as Box2D's context. User data stays on the Haxe side, kept by id, as a Haxe value can't cross into the module. The test checks
    the same steps make the same bits in Node and natively, and natively on four of Box2D's threads as on one.

    Why: Box2D's C API is already ids and plain structs, and the one agents and developers know, with Box2D's manual and samples
    written in it. Box2D is cross-platform deterministic since 3.1, and the same at any thread count. Generating the calls keeps 509
    functions in step with Box2D's description, and the next release's.

    What it costs: the module is 321 KB, 122 KB gzipped, and runs one worker, as it has no threads. A struct crosses as words both
    ways, so a call returning one copies it. A program on helix-box2d builds without hxcpp's `-std=gnu99`
    (`extraParams.hxml`'s `-D HXCPP_NO_GNU99`), as Box2D is C17. Natively a callback may run on one of Box2D's threads, which joins
    hxcpp's collector for the call.

    Rejected: box2d3-wasm's JavaScript names (Birch-san's binding of 3.1), which fewer know and which lag Box2D's releases. A
    Haxe-shaped object API (`world.createBody`), which nobody already knows.

89. **A kind is a word in a name: `2d` and `3d`, as `Ui` and `Html` are.** It revises the capital D that 2D and 3D had retained, the one
    exception to writing every part of a name as a word. Rob, 2026-12-04: "Same for Id, Html, 2d, etc", and "Everything haxe that isn't
    part of that api should be the upper-camel case". A type is upper camel case and a member lower camel case, each part a word with one
    capital, so `Mesh3d`, `Camera2d`, `Font2d`, `Transform3d` and helix-box2d's class `Box2d`. With the exception removed, any name is
    written without looking it up.

    helix-raylib is the exception that remains, as raylib's API is what it presents: raylib's names (`Camera3D`, `Texture2D`,
    `BeginMode3D`) retain raylib's spelling, and helix-raylib's own names beside them (`LoadEmitter3D`) are written the same way. A
    library's type used there retains the library's spelling (`Mesh3d`). Prose retains 2D and 3D, and a product's spelling (Box2D). An
    external name isn't changed: GLSL's `sampler2D`, WebGL's `texImage2D`, Direct3D, Jolt's and Box2D's C names.

    What it costs: `helix.geometry.Camera3d` and `helix.raylib.Camera3D` differ by one letter's case, in different packages, and the
    same for `Camera2d` and `Texture2d`. About 60 types and their 62 source files were renamed, with every caller, in one commit.
    Decisions above and the trial records retain the names they were written with.

    Rejected: retaining `3D` because OpenFL, Away3D and Godot write it so. They are other APIs' names, and helix's own rule is the
    one a reader applies.

90. **The kind ends a name, and a font, text and a model are plain.** It settles where `2d` and `3d` are placed in a name built on
    another type, and which types carry a kind. Rob, 2026-12-05: "We need to be consistent if we want predictable api for agents."

    The kind always ends the name: `AnimationTrack3d`, `TextureRegion2d`, `RayHit3d`, as Godot writes `MeshInstance3D` and Unity
    `RaycastHit2D`. Godot's one exception, `Texture2DArray`, isn't followed: `ShaderSamplerKind.Array2d`, which read as a two-dimensional
    array, is `TextureArray2d`. A word drops the ending only when it states its kind (`Quaternion`, `Frustum`), not when it is merely read
    so usually.

    A font is drawn in 2D and on a surface in 3D alike, as Godot's and Unity's `Font` is, so the font family is plain: `Font`, `Glyph`,
    `Kerning`, `GpuFont`, `TextLayout`, `TextAlign`, where they were `Font2d`, `Glyph2d`, `Kerning2d`, `GpuFont2d`, `TextLayout2d` and
    `TextAlign2d`. The family had been half marked (`Font2d` beside `FontKind` and `FontPacking`). A model is a model file's data, and a
    kind on it was read as the kind of its parts: `ModelImage3d` read as a 3D image. So helix-services' `Model3d` and `ModelImage3d` are
    `Model` and `ModelImage`, and helix-render's `GpuModel3d` is `GpuModel`. "Model" states 3D in practice only, which is why it is
    recorded as a decision and listed in check_names' PLAIN, not derived. An engine's model placed in a scene is of a kind (Gyre's
    `Model3d`, built from a `Model`), and a Gyre application names only the engine's.

    What it costs: helix-services' `Model` and `Font` share their names with raylib's, in other packages, so helix-raylib names the
    services' by their full names where both are used.

    Rejected: placing the kind after the word whose kind it states (`Animation3dLayer`, `Texture2dRegion`), which matched the type a name
    is built on. It required knowing which types exist, and neither Godot nor Unity writes it. And a `Resource` suffix on every resource
    (`SoundResource`, `ModelResource`): whether a type is shared and counted is its use, not its kind, as a `Mesh3d` loaded from a file
    and one created by `Mesh3d.fromSphere` show.

91. **What a service loads from a file is its `Data` (the stage rule).** It extends 90 to the types a helix-services loader returns. Rob,
    2026-12-05: "We need to be consistent if we want predictable api for agents." The type is the service's name in the singular with
    `Data` after it, without a kind: `ImageData`, `FontData`, `ModelData` and `AudioData`, where they were `Image`, `Font`, `Model` and
    `Sound`. `Data` marks the loaded stage: a file's contents decoded in memory, before anything is prepared for the GPU or placed in a
    scene. What the data contains keeps its name (`Mesh3d`, `Skeleton3d`, `Animation3d`, `Glyph`, `Kerning`, `ModelImage`), and so does
    a copy on the GPU. The prefix `Gpu` marks the GPU's copy of a type that also exists in memory (`GpuFont`, `GpuModel`, `GpuMesh3d`),
    and a type that exists on the GPU alone doesn't have it (`Texture2d`, `Shader`): the quiz's readers called `GpuFont` beside
    `Texture2d` a broken pattern, 8 of 8, when that reason was not stated to them. It supersedes 90's plain `Font` and `Model`.

    A sound read as it plays isn't in memory, so `Sound` is two types: `AudioData`, decoded whole (`Audio.load`) or created from samples
    (`Audio.createAudioData`), and `AudioStream`, opened by `Audio.stream`. `Audio.play` plays data, `Audio.playStream` a stream, and
    each playing is a `Voice`. `Shader` is the other recorded exception: a compiled program, not a file's contents.
    `ShaderSamplerKind.TextureArray2d` is `Texture2dArray`, as GLSL, WebGL, Godot and Unity spell it. It is the one recorded exception
    to the kind ending a name, and supersedes 90's `TextureArray2d`. The names agents reach for first (`Image`, `Sound`, `Music`, `Font`, `Model`) are deprecated typedefs in the
    services' packages, whose warnings name the type. check_names reports a loader whose type doesn't end in `Data` and a use of a
    redirect.

    The evidence, a naming quiz of 108 Sonnet runs. With no rules stated, agents wrote `Image`, `Sound` and `Font` 20 times of 20, and
    split 11 to 9 between `Model` and `ModelData`. With the stage rule stated, they wrote `ImageData`, `AudioData`, `FontData`,
    `ModelData`, `AudioStream` and `Voice` 16 times of 16 each, and never put `Data` on a mesh or a skeleton. Reading code in these names
    without docs, 8 of 8 read `Data` as the loaded content in memory, before a GPU or live object, and none read a missing `Data` as "not
    shared". A streamed sound was given its own type in 52 of 52. `Texture2dArray` was written 47 times of 52, and 27 of 32 with the rule
    that the kind ends a name stated.

    What it costs: four types and their callers renamed, and `Audio`'s members split between data and streams (`unload` and
    `unloadStream`, `Voice.data` and `Voice.stream`). The services' names no longer share raylib's, so helix-raylib imports them again.

    Rejected: `Data` on `ModelData` alone, which isn't derivable, as it requires knowing which object names exist. `Data` on every
    resource (`MeshData3d`): a mesh made in code isn't loaded. A `Resource` suffix, as 90 rejected it. And `Sound` for the playing type:
    `Voice` was written 52 times of 52.

92. **The redirects are removed, and each library carries an `llms.txt`.** It revises 91's redirects: helix-services' `Image`, `Sound`,
    `Music`, `Font` and `Model` typedefs are deleted, with check_names' rule that reported their use. It returns to the rule that an
    old name isn't preserved beside the new one (CONVENTIONS, Backward compatibility). Each library carries a one-page `llms.txt`
    beside its `api/`, starting with helix-services: what it is, how its services are constructed and polled, their signatures as the
    API reference writes them, its naming rules, and the names other frameworks use mapped to its own. `gen_apidoc` checks it against
    the reference.

    The evidence, two trials on 2026-12-05. Over 65 Sonnet runs (31 on a small stand-in library, 34 on helix-services, a type check
    only), an entrant never wrote a deprecated name, so a warning was never produced. Every entrant read before it wrote. With the
    source alone, all 6 entrants porting code that used `Image`, `Font`, `Sound` and `Music` opened the redirect files to read the
    mapping. A one-page `llms.txt` with the same mapping halved the cost ($0.10 against $0.19 a run) and cut the reading to a third,
    and an entrant with it never opened a redirect file. The generated API reference cost as much as the source or more ($0.20 to
    $0.25).

    Not shown: whether a warning alone changes what an agent writes.

93. **A group of voices is an `AudioGroup`.** helix-services' `Group` is `AudioGroup`, with every caller. A type is read where it is
    imported, beside an application's nodes, UI and physics, where "Group" doesn't state its field. Its neighbours `AudioData`,
    `AudioStream` and `AudioEffects` carry the word. Its members and the calls that return it keep their names: `Audio.createGroup`,
    `Audio.master`, `Voice.group`.

94. **Gyre's scene is paused, and each thing has a `processMode`.** Gyre takes Godot 4's model in place of its draft's suspension.
    `Scene.paused` stops the scene, and `Scene.pausedNow` is also true while the window is hidden, or unfocused with
    `Application.pauseWhenUnfocused`. A node and an `AudioPlayer` each have a `processMode`: `Inherit` (as its parent does, the
    default on a node), `Pausable` (stopped while the scene is paused) or `Always` (run either way). A scene's root counts as `Pausable`.
    A thing's own `pause()` is its own state, `PlayState.Paused`, and isn't changed by the scene's pause. Rob, 2026-12-06: the draft's
    two words for stopping, paused and suspended, were awkward.

    Time follows the model engines share. The game reads a clock the loop advances by the frame's delta, by 0 while paused; the UI and
    what is `Always` read the frame's real delta; time missed while paused is never executed later. Sound is the exception, as it is
    played on the device's own clock: each `AudioPlayer` stops its own voices and starts them again, so helix-services doesn't know an
    engine's pause.

    Behaviors are a later and separate slice: an addable `Behavior` class, any number on a node, with typed fields as its parameters,
    called each step and frame and following its node's `processMode`. `WhenPaused` and `Disabled` are added to `ProcessMode` when
    something requires them.

    Rejected: `Application.suspended` with `suspendedAudio` (two words, and a group deciding what a pause covers); an
    `AudioGroup.paused` or `AudioGroup.suspended` in helix-services (an engine's pause placed in the services); `pauseMode`, renamed
    once nodes execute code; `Stop` and `Continue` as the values, verbs that read as commands sent down the tree; clocks assigned to
    each object, and a scene stack, each more than a pause requires.

95. **Gyre links only the parts an application requests.** Gyre follows CONVENTIONS' rules on optional collaborators: each
    `Resources.load…` call installs its own part (`loadModelData` alone names `Models`, and installs its poll, reload and release),
    `Application` keeps a hook for each optional service in place of a typed field it polls, and a service on `Application` is
    installed when it is first read. `Resources.preload(path)`, which chose a loader by the path's extension, is removed: a scene calls
    the typed loads in its `preload`, and is entered once they are ready. Rob, 2026-12-06: Godot's web export carries the whole engine,
    and Haxe's dead code elimination removes a system only when nothing that always executes names it. The JS size of Gyre's example
    is measured before and after, and of an application that loads one image.

    With it, two doc comments are corrected to what the loop does: `new Application` opens the window, as SDL opens it when it is
    created, and `run` starts the loop; and `changeScene` calls the next scene's `preload` and waits for its requests, then the current
    scene's `exit`, then the next scene's `enter`, so a resource both scenes request isn't loaded again.

    Sound follows the same rule. `Application.audio` is removed, and replaced by `masterAudio` and `createAudioGroup(?parent)`, so
    every sound is played by an `AudioPlayer`, and the audio is installed by the first player or group. A scene owns its audio as it
    owns every other object: a player belongs to its scene and is disposed with it, an application doesn't own a player, and each scene
    plays its own music. `Resources.createAudioData` takes the samples and their channels, as the services' `Audio` isn't reached
    otherwise. The saves and touch are read from the application's start, so each is installed as the application starts when the
    application names `Application.saves` or `Application.touched` (a class's `__init__` adds the start hook, as CONVENTIONS describes
    for helix-raylib's drops). Rob, 2026-12-06: a music player continuing into the next scene was the open point, and is answered by
    the scene owning its objects. Rejected: an application-owned player, which a scene's pause and disposal wouldn't cover.

96. **A Gyre handle isn't null.** `ResourceHandle.none` is the handle that doesn't refer to any resource, the value 0, and is
    assigned to a handle of any type. null written where a handle is expected is refused as the application builds, on every target: a
    macro the library's `extraParams.hxml` executes reads the typed code (assignments, variables and fields, arguments, returns and an
    object's fields) and reports each. hxcpp refused it already, as a handle is an integer, while JS and the interpreter accepted it
    and the handle then read as null. Rob, 2026-12-06: tested earlier, `= 0` failed on every target and `cast 0` compiled everywhere.
    Rejected: `@:notNull` on the abstract, which JS ignores; a sentence in the doc comment in place of a refusal.

97. **Gyre draws on helix-platform directly, not on helix-raylib or helix-render.** It reverses 53's line that a retained engine is
    tried on helix-raylib itself. Gyre's renderer, `helix.gyre.renderer` (engines/gyre/RENDERER.md), draws on `IGraphics` as
    helix-raylib does. Code that helix-raylib, helix-render or helix-legacy already contains is cribbed into it: copied and refactored
    to Gyre's requirements, not linked. 53's rule stands, and Gyre is its second engine: a layer shared between engines is extracted
    once the second engine exists, so a part moves down into a library both engines share once both contain it and the two copies
    agree. The parts expected to move are the bone palette, the shadow fits with `shadows.glsl`, `pbr.glsl` with `lights.glsl`, the
    lights' scoring and the split of an instanced draw by place, the particles, the quad batch, the GPU copies' tables and the text
    layout. Each moves when its second copy exists, not before. Rob, 2026-12-06: the proposal agreed, its questions decided but the
    fonts. Gyre's sizes are gated against helix-raylib's matching rungs (within 2 KB gzip, 39's bar), its bunnymark at 200k against
    raylib C, and its robots within 10% of helix-raylib.

    Rejected: Gyre on helix-raylib, which places raylib's API, its globals and its rlgl-shaped `Frame` between a retained scene and the
    platform, so an application carries both designs, as 53 measured for helix-render under helix-raylib; and Gyre on helix-render,
    set aside by 53 after failing its gates.

98. **A resource is reusable data, loaded or created in code, shared through a handle and counted by its users.** Gyre's definition
    is widened from the data loaded from an asset to wgrender-c's: any data an object uses that is shared, whether a file was read
    for it or code generated it. Rob, 2026-12-06: a material and generated data are shared and counted as loaded data is. A
    `Material3d` is a resource: `Resources.createMaterial3d(?shaderHandle)` returns a
    `ResourceHandle<Material3d>`, whose resource is set by the application. The scene whose code creates it retains it, and so does each model
    or part it's assigned to (`Model3d.materialHandle`, `MeshPart3d.materialHandle`), and it is released with its last
    use, its uses of its texture and its surface shader ending then. A model file's materials are resources too, shared by every model
    created with the file's data, and a copy for one model is another created resource (`Resources.cloneMaterial3d`, which replaces
    `Material3d.clone`). The name stays `Material3d`: `Data` is the stage rule's name for what a services loader decodes from a file
    (91), and a material isn't that.

    The same rule covers other generated data. A mesh created in code is `Resources.createMesh3d`, placed with `Model3d.fromMesh`. A
    surface shader is retained with `Resources.createShader`, from `Material3d.compileSurface`, which stays a static macro as a Haxe
    macro can't be a member. A render target follows when a post effect requires one. A resource created in code is counted as a
    loaded one is: the scene whose code creates it retains it in place of the application's claim, `Resources.release` ends that
    early, and one created before the first scene's `preload` is retained until `release`. It answers RENDERER.md's question 3. The
    creation of materials is refused until the renderer builds `Material3d` (its step 4). The counting of created resources and
    `createShader` are built.

    Rejected: a material as an object owned by the scene whose code created it, RENDERER's recommendation, which counts a file's
    materials and an application's apart; `MaterialData`; a `dispose` on `Material3d`; and `Resources.release` as the only end of a
    created resource's life, which a scene change didn't reach.

99. **Gyre reads a baked font without the rasterizer.** `Resources.loadBmFontData(path)` reads a BMFont's `.fnt` and its PNG pages
    through the assets and the images alone, and doesn't construct the services' `Fonts`, whose constructor takes the platform's
    rasterizer. Its assembly is cribbed from `Fonts.loadBmFont` (`BmFontReader`), and moves into a shared library once a second engine
    requires it (53's rule). helix-services is unchanged. `loadFontData(path, size)` keeps reading TrueType and OpenType, and its first
    call installs `Fonts` and the rasterizer. `tools/build_font.py` bakes a font at given sizes into a `.fnt` and a gray page, or a
    distance-field atlas: the native rasterizer's glyphs (helix-platform's stb_truetype adapter), packed by `Fonts.packFont` as
    `Fonts.load` packs them, then read back through `Fonts.loadBmFont` and compared. The built-in font is helix-raylib's bitmap sheet at
    20 design pixels. It answers RENDERER.md's question 2. `Sprite3d` gains `materialHandle`, counted as 98 counts a model's. Rob,
    2026-12-06: baked fonts in Gyre without the rasterizer, a tool to bake them, and TTF behind its own load.

    Measured, a page that loads one font in a scene's `preload` (-dce full, the analyzer's optimizations): a baked font 129.2 KB raw,
    28.7 KB gzip, without `Fonts` or a rasterizer; a TrueType font 145.5 KB raw, 31.7 KB gzip, with both. JetBrainsMono-Regular.ttf
    (274 KB) at 20 pixels bakes into 28 KB, 12.8 KB gzip. A BMFont holds whole pixels, so an advance of 9.09 pixels is 9.

    Rejected: `loadFontData` choosing its reader by the path's extension (RENDERER's recommendation), which links every reader into an
    application (CONVENTIONS: a library chooses from what the application wrote).

100. **helix names the window and the display accurately; helix-raylib keeps raylib's words.** A screen, or a display, is the physical
     output: a monitor, a laptop's panel, a phone's screen. A window is the box the application runs in. raylib flips the two: its
     `GetScreenWidth` is the window's drawing area, and its `GetMonitor*` read the displays. Rob, 2026-12-07: helix's own libraries and
     Gyre use the accurate words, and helix-raylib retains raylib's names and behaviour, mapping them internally. helix-platform's
     `IWindow` names its outputs displays (`displayCount`, `displayIndex`, `requestDisplayIndex`, `getDisplayName`, `getDisplayX`,
     `getDisplayY`, `getDisplayWidth`, `getDisplayHeight`, `getDisplayRefreshRate`), as SDL3, Apple and Windows do, since a phone's
     screen or a laptop's panel isn't a monitor. helix-services' `Screen` (a design size fitted to the window, its viewport and safe
     area, fullscreen requests) describes the window, so it is `Window` in `helix.services.window`, with `WindowOptions` and
     `WindowFit`, constructed over the platform's `IWindow` as `Screen` was. Its `toScreenX` and `toScreenY` return framebuffer
     positions and are `toFramebufferX` and `toFramebufferY`, the pair of `toDesignX` and `toDesignY`. Gyre's `application.screen` is
     `application.window`. helix-raylib's `Screen` extra, its `GetScreen*` and `GetMonitor*` are unchanged.

101. **Gyre's nodes have a world place and a drawn place, read by two computations.** A node moved in fixed steps is drawn between its
     last two steps, so where it is drawn in a frame differs from where the simulation set it. `Node3d.computeWorldPosition` and
     `computeWorldDirection` return the simulation's values, the same in `fixedUpdate` and `update`. `computeDrawnPosition` and
     `computeDrawnDirection` return where the node is drawn this frame: between its last two steps for a node moved in steps or a node
     under one, the world value otherwise. Simulation code reads the world pair, and a camera, a UI marker or an effect placed in
     `update` reads the drawn pair. The drawn pair is installed by use (95): its first call installs the steps' records. Rob,
     2026-12-07: the explicit pair, as the earlier frameworks by the same author found necessary.

     The camera's `follow` is applied after the fixed steps and before `update`, so `project`, `computeRay` and `isInView` in `update`
     read the camera of this frame. The walk applies the follow again only when `update` moved the target or the camera, changed the
     offset or set another target, starting from where the camera was before the first application, so a smoothed follow advances
     once a frame.

     Rejected: the world computations returning the drawn value when called in `update` and the simulation's in `fixedUpdate`. One call
     would then return two values for one node in one frame, depending on where it is called, a timer's or a tween's callback being
     neither. Simulation code moved from one to the other would change its results silently, and a test reading the node outside the
     loop couldn't tell which it read.

102. **Gyre's batch node: one UI node drawing many quads of one image, its arrays the application's to write in place.**
     `UiImageBatch` is a `UiNode` for more quads than a node each can draw: bullets, sparks, a crowd, a bunnymark's bunnies. It is
     placed, anchored, shown and parented as any UI node, and its quads are drawn in their order at the node's place in the UI's order,
     in design pixels from the node's top left. `quadCount` sets how many are drawn. The quads' values are arrays the batch owns:
     `positions`, `sizes`, `rotations`, `regions` and `tints`, which the application writes into directly. The application and the
     engine are one Haxe program, so a setter for each value would only copy what the array already holds, and a call for each quad is
     what the batch exists to avoid. An array grows by doubling, is replaced when it does, and doesn't shrink until `trim`. An array the
     application never reads isn't read by the draw either: the first read of `sizes`, `rotations`, `regions` or `tints` starts using
     it, and before it every quad is drawn at that array's default without the array being read, so a batch of moving quads of one
     image writes its records from `positions` alone. A quad at 0 radians isn't turned, so it doesn't cost a sine and a cosine. The
     arrays are `Array<Float>` and `Array<Int>`: natively hxcpp's arrays are written and read inline, where `haxe.io.Float32Array`'s
     every access is a call with a bounds check, and in a page a packed `Array<Float>` is as quick to write. The records are written
     straight into the quad batch's records in one loop, without a call for each quad, and a batch by alpha joins the run of the nodes
     beside it of the same image. `pivotX` and `pivotY` (0.5 by default) and `blend` (Gyre's `BlendMode`, `Alpha` by default) are shared
     by the batch. A static batch (`isStatic`) writes its records into a buffer of its own once, again after `invalidate` or a change to
     its count, image, pivot or opacity, and is placed at the node through the view, so moving the node doesn't write it again. The
     quads don't receive input, and `hovered` reads the node's rectangle as any node's. An application without a batch doesn't link
     it (95). Rob, 2026-12-08: the batch node, modelled on an earlier framework's sprite batch by the same author.

     Rejected: a method for each quad's values (`setQuad(index, x, y, ...)`), a call for each quad; a record for each quad as an object,
     an allocation for each and a field read through a pointer; the values copied from the application's arrays at each frame; and
     `haxe.io.Float32Array` for the arrays, slower to write natively. `SpriteBatch2d`, the same in the 2D scene, follows with the 2D
     slice.

103. **A Gyre scene contains layers, each a tree and its camera, drawn in order under the UI.** `Scene.layers`, `addLayer` and
     `removeLayer` replace the scene's fixed `root` and `camera`, which are removed with every caller. A `Layer` has a `name`, `visible`
     and a `processMode`, which a layer's root runs as. `Layer3d` contains a `Node3d` tree (`root`) and its `Camera3d` (`camera`). The
     layers are drawn first to last, the depth cleared before each after the first, and the UI over them all. A 3D layer's lights,
     shadows, particles, blended pass and camera follow are its own tree's. A layer in a scene is disposed with the scene's nodes, and
     a removed layer isn't disposed. A scene without a layer draws its background and its UI. The depth is cleared by one triangle at the far plane, its
     colors masked, as the platform's screen pass clears the depth only as it begins. Rob, 2026-12-08 (SCENE2D.md, question 1):
     a 2D application doesn't link the 3D tree, its walk, its culling or the camera's matrices. A 2D backdrop behind a 3D scene,
     parallax by layers with cameras of their own, and a minimap are each one more layer. A second fixed tree isn't faster, as either
     way the frame is one walk and one pass for each tree. An application that doesn't construct a `Layer3d` doesn't link
     `Node3d` or `Camera3d`, measured by the 1-window, 2-ui and 3-text rungs.

     Rejected: `Scene.root2d` and `Scene.camera2d` beside the 3D tree in a fixed order (3D, then 2D, then the UI). It doesn't
     change existing code, and a first 2D scene is one line shorter, but it can't put 2D behind 3D, and every application links both
     trees.

104. **A Gyre image batch's arrays mark their writes, so the batch writes its quads to the GPU only after a change.**
     `UiImageBatch`'s `positions`, `sizes` and `rotations` are `BatchFloats`, and its `regions` and `tints` are `BatchInts`. Each is read
     and written by index as an array is, and a write stores the value and a mark. At a draw after a write, or after a change to
     `quadCount`, `imageHandle`, the opacity or the image's texture, the batch writes its records into a copy on the GPU. The draws
     between draw the copy, placed at the node through the view. Records that change at consecutive draws are uploaded into stream
     buffers instead, and the first draw without a change copies them once more. An application doesn't set a mode or request an
     upload: `isStatic` and `invalidate()` are removed. Rob, 2026-12-08: a mode and a call are what an application could get wrong. A
     batch marked static and written without `invalidate()` is drawn stale, and a batch left dynamic is written each frame though it
     doesn't change. With the marks, every batch reuses the GPU's copy on a frame without writes.

     The cost, measured 2026-12-08 on the bunnymark in a page over Vulkan, headless: from 10k to 200k bunnies the ranges of a frame's
     time before and after overlap (200k: 1.52 to 1.75 ms before over 5 runs, 1.62 to 1.77 ms after over 6). The most bunnies sustained
     at 59 frames a second were 1,868k and 1,885k before and 1,750k and 1,788k after, in the calm runs, about 5% fewer, from two runs
     each. An array isn't a plain `Array`: a `for` loop reads the values of the quads without an allocation, and `fill` and `copyFrom`
     take the place of an array's other members. `swapQuads`, `copyQuad` and `removeQuad` move a quad's values in all five arrays at
     once, `removeQuad` moving the last quad into the removed quad's place. A quad's values are spread over five arrays whose lengths
     the batch sets from `quadCount`, so an array doesn't have `push`, `pop`, `resize` or `sort`. A sort accepting a function is left
     out, as hxcpp boxes the values passed through a function value.

     Rejected: `isStatic` and `invalidate()`, the batch as first built (102), for the reasons above.

105. **A Gyre 2D layer's unit is a design pixel, its camera's position the view's middle, and its nodes are drawn in three orders.**
     `Layer2d` contains a `Node2d` tree (`root`) and its `Camera2d` (`camera`), and `Sprite2d` draws an image's region in it (SCENE2D.md
     step 2). A unit is one design pixel at a zoom of 1, `x` grows to the right and `y` downward, as in the UI, Tiled, Godot and raylib,
     and a turn is in radians, clockwise on the screen, as helix-math's `Transform2d` turns. The camera's position is the middle of the
     view, as Godot's and helix-geometry's centred cameras are, so a follow, a zoom and a shake are about the middle. A new layer's
     camera is placed at half the window's visible area, so the layer's origin is the window's top left corner, and a sprite at
     100, 80 is drawn where a `UiImage` at 100, 80 is. It follows the window's size until the application moves it, follows a node
     or fits a box. `Camera2d.fit` displays a box whole in the view's middle by setting the position and the zoom, the window's longer
     side displaying more of the layer, for a level shown whole on any window's shape. The nodes are drawn in the tree's order, a node
     before its children, as the UI's are. `sortChildrenByY` draws a node's children by their drawn `y`, for a view from above.
     `zIndex`, added to the parent's, draws a node over every node of the layer with a smaller sum, equal sums in the tree's order,
     for a node drawn out of the tree's order without moving it in the tree. Godot has all three. Both sorts are stable and linked
     by their first set (95), and a layer whose sums are all 0 isn't sorted. A 2D layer doesn't test or write the depth: it is drawn
     at its place among the scene's layers, over the layers before it, and a 3D layer after it clears the depth as after any layer.
     Rob, 2026-12-08 (SCENE2D.md, questions 2 and 3): units that match the UI's, so a sprite and a UI node agree without a
     conversion, and the orders a 2D game requires, none of them paid for by a layer that doesn't use it.

     Rejected: the camera's position at the view's top left, which makes a follow, a zoom and a shake offset by half the view; a unit
     of one world unit drawn at a fixed number of pixels, which every sprite's size would be converted into; and `y` upward, which
     differs from the UI, the image's rows and Tiled.

106. **Gyre's paths are Recast and Detour's, in helix-recast, a library with an API of its own, and are built from the level's colliders.**
     helix-recast binds Recast and Detour 1.6 as helix-jolt binds Jolt: vendored, compiled in by hxcpp natively, and a module a page
     fetches (38 KB gzip). `NavigationMeshData` is built from triangles, and Gyre's `NavigationMesh3d` builds one from the solid colliders
     under a node, so what stops a body and what a path goes around are the same, a wall that isn't drawn included. `NavigationPath3d` and
     `NavigationMesh3dOptions` are the library's, used by Gyre as they are. Rob, 2026-12-23.

     Its names aren't recast-navigation-js's, as helix-jolt's are JoltPhysics.js's. That binding takes a body's size in cells, allocates
     its results at each search, and doesn't state that a path ends short of the place requested, which a game asks first.

     The C libraries' `qsort` leave equal elements in different orders, and `cosf` differs in its last bit, so Recast is compiled with a
     sort of helix-recast's own and is passed the slope's cosine. The tests compare the corners of 379 paths between Node and hxcpp, to the
     bit.

     Rejected: a navigation mesh written in Haxe, which would save a page's module at the cost of a voxelizer, a triangulation and a
     search to maintain; and building it from the models as drawn, which a collider without a model isn't in.

107. **Gyre merges models into one with `Model3d.fromModels`, models in and a model out, as helix-raylib's `LoadModelFromModels`.** A
     character's pieces are bound to a skeleton passed, by bone name, and merged into a mesh for each material, a color that alone
     differs written into the vertices. Without a skeleton the models are placed by their transforms, so a map's buildings merge by the
     same call. The new model's data is a resource, so a crowd is created from one merge. Rob, 2026-12-23.

     Why: a character of 23 pieces is 46 draws a frame with its shadow, and 2 merged. In a page at 60 frames a second, a frame of a room
     with one such hero took 1.06 ms in place of 1.52, a quarter of the difference from the WebGL2 adapter's own change below.

     `ModelData.meshBoneIndices` states the bone each mesh is placed under, which the models service computed and discarded: Gyre read a
     model's file a second time for it, and drew a sword a frame or two after the hand.

     The vertices' colors are 8 bits a channel in linear light, too few for dark colors, so the material retains the group's greatest of
     each channel and a vertex its share of it.

     The WebGL2 adapter retains a vertex array for a layout with any static buffer, not only static ones, and sets a stream buffer's
     pointers again only when its records start elsewhere. It doesn't write a uniform block again whose bytes are the last draw's.

     Rejected: taking the skeleton from the first model that has one, as an outfit's piece may contain only the bones it follows; and
     taking data's handles, which don't state where a building stands.

108. **Gyre's agents move bodies by velocity, and helix-recast computes the velocities of a whole crowd in one call.** `NavigationAgent3d`
     follows a path and sets its body's velocity, so the body meets walls, steps and triggers as any other. `NavigationCrowd` is
     Detour's obstacle avoidance over a list of bodies, and doesn't move them. Rob, 2026-12-23.

     Rejected: Detour's own crowd, which moves its agents itself on the navigation mesh, so each body would be in two places at once.

     It differs from Detour's crowd in two ways, chosen by a circle of 12 crossing, a pack of 50 around one place, and two groups of 15
     passing. A body brought nearly to a stop bears a sixth of a turn to one side: without it, the 12 stopped for each other in the
     middle and didn't move again. And the time to a collision weighs twice what Detour's crowd gives it, so the pack doesn't overlap. A
     deeper search of velocities piled the pack up.

     `cosf` and `sinf` are helix-recast's own in it, as `qsort` is (106). The tests compare a crowd of 60 between Node and hxcpp, to the
     bit.

     A path is `isPartial` where it was `reachesEnd`, Unity's and Detour's word for it.

109. **A Gyre material reads a metallic-roughness texture, a normal map and an occlusion texture, a file's or the application's.** Without
     them a file's surface was drawn wrong, not only plainer: its metallic factor is often 1 with a texture that lowers it, so skin and
     cloth were drawn as metal, darker. Rob, 2026-12-23.

     A lit material with any of them is drawn through programs of its own, so one without them costs what it did. A surface shader reads
     them under a uniform instead, as programs of its own for each would compile four more for every surface shader.

     The normal map's directions are computed in the fragment stage from the position's and the texture coordinate's change between
     pixels, so a mesh doesn't contain tangents.

     Rejected: tangents computed at the first draw, as helix-raylib does, for 16 more bytes a vertex; and one lit program that reads white
     texels for the textures a material doesn't have.

110. **A page draws at the device's pixel ratio up to a limit, `maxPixelRatio`, in place of `highDpi`'s all or not.** A phone's ratio is
     often 3, where 2 is sharp at 4 times the pixels of 1 and 3 is 9 times. `DomWindowAdapterOptions.maxPixelRatio` and Gyre's
     `ApplicationOptions.maxPixelRatio` are 1 by default, so 50's default stands. helix-raylib's `FLAG_WINDOW_HIGHDPI` sets the
     device's ratio, without a limit. The ratio follows the device's at each resize, as a page is zoomed or moved to another screen.
     `Window.pixelRatio` returns it, so a text's least height may be stated in CSS pixels. Rob, 2026-12-30.
