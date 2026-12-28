# Conventions

Rules for the code: the libraries' public API and their examples. Names are predictable from what they do, so a reader locates an API
before reading it. How work on the repository proceeds is in [CONTRIBUTING.md](../CONTRIBUTING.md).

## Backward compatibility isn't maintained

There aren't any users to protect. When an API changes, every caller changes with it in the same commit: examples, tests and tools.
An old name, an old signature or an old behavior is never preserved beside the new one, whether by an alias, a deprecated
wrapper, a compatibility flag or a shim.

## Platform and services are constructed

Platform and services offer classes an application constructs: adapters, services, caches, timers. They don't contain a static that builds a
service when first touched, or anything that installs itself into a loop or is bundled with everything else, so an application includes only
what it constructs, and `-dce full` removes the rest. A thing an application creates for itself is an ordinary class with instances; what
several of them share is passed in, not reached for.

The layers above (the runner, an engine presenting a known API) may own the loop, and build a feature when its API is first touched where
the API they match requires it. A game on them includes what it uses (DECISIONS 15).

## An application links only what it names

What an application includes is what `-dce full` can't prove unused, so a library is written for the compiler to see what each
application uses (DECISIONS 30):

- **A library chooses an implementation from what the application wrote,** never from a string, an extension or an enum value the
  application passes as it runs. Readers, decoders, codecs, cache policies and sources are classes the application constructs and passes
  in, or functions it calls by name: `Models.loadGltf`, not a load that reads the extension and so includes every reader.
- **An optional collaborator is reached only from the call that requests it.** Code that always executes (a poll, a frame's end)
  stores a hook that call installs, never a typed field it tests for null: a typed field links its class, and the class all it
  reaches. helix-raylib's frame stores `Frame.ended`, which `Runtime.screenshots` adds to; its poll calls `Runtime.dropping`, which
  `DroppedFiles` sets in its `__init__` when the application names `IsFileDropped` or `LoadDroppedFiles` (from the application's start,
  as raylib reads every drop).
- **A value's type is never inspected as the application runs** (`Type`, `ValueType`, `haxe.rtti`, `js.Boot.getClass`) outside tools
  and macros, and a library never marks anything `@:keep`, which links it into every application that types it. Where an API takes a
  value that doesn't have a type (parsed JSON, raylib's `void *` and varargs), `Std.isOfType` tests it against the few kinds it can be.
- **A layer presenting an API that chooses as the application runs narrows the choice as the application builds.** raylib's `LoadModel`
  reads the file's extension; helix-raylib's `LoadModelAsync` is a macro that, given a constant name, calls that extension's reader alone
  (DECISIONS 29), and chooses as the application runs only for a name it can't know.

`tools/gen_sizes.py --check` enforces it on the size ladders: each rung's `Main` declares in `@:adds` the library packages, modules
or classes it adds (helix-math's, helix-geometry's, helix-render's and helix-services' assets by class, never a whole package, so a class
a later rung links without naming it is caught, and `haxe.crypto.Sha256`, which a page doesn't link: a `ManifestCache` hashes with the
browser's digest there, and with it natively), and a rung linking a library class that isn't declared by any rung up to it, a declaration
it doesn't link, run-time type inspection, or a library's `@:keep` fails, read from the build's `-xml` and a macro
(`tools/haxe/Kept.hx`).

## Names

The API uses what Haxe gives: properties for values, classes for kinds, methods named for what they do. The earlier C frameworks' rules
(a method for everything, so a binding could be generated from it, and a type field instead of a class) were theirs, not Haxe's, and
were discarded.

| Kind | Form | Example |
| --- | --- | --- |
| A value | a property, read and assigned | `window.title = "Asteroids"`, `time.scale = 2`, `voice.volume = 0.5` |
| Several values set at once | `setX(...)` | `node.setPosition(x, y, z)` |
| A state now (a bool) | an adjective property, or `isX` when the state is a noun | `time.paused`, `node.visible`, `collider.isTrigger` |
| A state queried with an argument | `isX(...)` | `gamepads.isButtonDown(0, South)`, `input.isDown(Key.A)` |
| Whether something is there | `hasX(...)`, naming what it looks for; never a bare `has` | `saves.hasKey("level")`, `config.hasOption("speed")` |
| Whether an action is possible here, so whether to offer it | `canX()` | `window.canMove()`, `window.canClose()` |
| Request what the platform may refuse or grant later | `requestX(...)` | `window.requestFullscreen(true)`, `window.requestSize(800, 600)` |
| An action | a verb | `window.close()`, `audio.stop(voice)`, `assets.read(path, done)` |
| A count or a limit | a property naming what it counts, ending in `Count`; an array of counts ends in `Counts`; the limit first | `events.gamepadCount`, `graphics.msaaSampleCount`, `graphics.maxMsaaSampleCount`, `wav.channelCount` |
| A count for each of something, where `Count` alone would read as a total | the things counted, plural, then `Per` and what each one is counted for; the limit first | `graphicsSettings.maxLightsPerPixel`, `options.maxStepsPerFrame`, `font.unitsPerEm` |
| How far a sequence runs | `length`, or a name ending in `Length`, in the sequence's own elements (a string's characters, an array's items, a buffer's bytes), its positions 0 to the length less one | `bytes.length`, `bytes(buffer, messageLength, arrivalTime)` |
| An index | a property naming what it indexes, ending in `Index`; an array of indices ends in `Indices`. A mesh's vertex indices stay `indices`, as glTF and raylib name them | `GltfNode.meshIndex`, `GltfMaterial.baseColorImageIndex`, `ModelData.meshMaterialIndices`, `MeshData.indices` |
| Populate what it's given | a verb, not a property | `camera.computeRay(x, y, ray)`, `node.computeWorld(out)` |
| A command for what follows in a pass | `applyX(...)` (sokol's word) | `graphics.applyViewport(...)`, `graphics.applyScissor(...)` |
| A call issued on its own, not in response to a request | an `onX` property, null when there isn't one; never a method | `window.onClose = save` |
| Remove one or all | one verb, the noun singular and plural, or `X` and `XAll` for a verb of its own; never a bare `clear()`. Emptying a value is `makeEmpty()` | `files.deleteFile(path)` and `deleteFiles()`, `saves.deleteKey(key)` and `deleteKeys()`, `actions.unbind(...)` and `unbindAll()`, `bounds.makeEmpty()` |

- **A bool state is named as English says it:** "the node is visible" gives `visible`, and "the collider is a trigger" gives
  `isTrigger`. A word that fits after "a" is a noun and takes `isX` ("a trigger"), and one that doesn't is an adjective and stays bare
  ("a visible" doesn't fit).
- **A parameter containing a count or an index is named as such a property would be:** `window.getDisplayX(displayIndex)`,
  `MeshData.fromSphere(radius, sliceCount, stackCount)`, `gltf.setBuffer(bufferIndex, bytes)`. A handle, an id or a slot isn't either, and
  retains its own noun (`audio.stop(voice)`, `gamepads.getAxis(slot, axis)`, `touch.getX(id)`); a number of bytes is a size, named for
  its unit (`capacityBytes`, `usedBytes`). A count and a length differ: a count is how many of a kind there are, the things apart
  (`boneCount`, `vertexCount`), and a length is how far one sequence runs, indexed from 0 (`messageLength`, the part of a buffer a
  message occupies); a size is an amount of memory or storage, not a run of a sequence (`capacityBytes`), and an amount queued is
  counted (`getQueuedFrameCount`, `getOutgoingByteCount`). What's indexed has a length;
  what's queried for "how many" has a count. `tools/check_names.py` checks every field and parameter whose doc comment calls it an index
  or a number of things.
- **A value is a property.** One that must act when assigned has a `set_` accessor; one read back from somewhere else has a `get_`;
  one that can't be assigned is `(default, null)`. A record created whole and never changed after (`Touch`, a parsed header, a
  progress report) declares `final` fields. A public field is never a bare `var` that something else synchronizes by hand.
- **Settings reside on the object itself,** or on a part of it that's optional as a whole (a light's `shadows`).
- **A property clamps; a method may refuse.** Assigning can't return a result, so a property takes what it's given, clamped to its range,
  and its doc comment states the range. Whatever can be refused or decided later is a method returning `Bool`: `requestSize`, `add`,
  `load`'s result.
- **`request` returns whether it requested, not whether it was granted.** The result arrives later, at its lambdas: `done` when
  granted, `failed` with the reason when refused. They are optional; a caller that doesn't require the result doesn't pass either.
  `can` indicates whether to offer the request at all.
- **A value-like type's method that changes it returns it,** so calls chain: the math types and `ImageData`
  (`bounds.makeEmpty().expand(x, y)`, `transform.yaw(turn).moveForward(step)`, `image.grayscale().contrast(20)`). One that can refuse
  at once returns `Bool` instead, and doesn't chain. A command on a service or a device (a platform interface, `Audio`, a `Voice`,
  `graphics.applyViewport`) returns `Void`, or `Bool` when it can refuse: chaining side effects doesn't gain anything.
- **A value type's operations write into an optional out, last, and return it:** `a.add(b, ?out)`, `v.normalize(?out)`,
  `m.append(other, ?out)`. Omitted, it creates a new value and its own remains unchanged; given the object itself, it works in
  place (`v.normalize(v)`), so an operation has one name and doesn't have an in-place twin, and calls chain through the out
  (`a.add(b, a).scale(2, a)`). The out may be any of the inputs: each is read before anything is written. Only what changes the
  object's state rather than creating a value is a plain verb on it (`set`, `copyFrom`, `makeEmpty`, `transform.yaw`). A value an
  operation may not have returns null, out unchanged (`m.invert(?out)` for a matrix without an inverse).
- **A value type's other methods are named for what they return.** A static `fromX(..., ?out)` builds one from what it's given
  (`Matrix4.fromPerspective`, `Quaternion.fromAxisAngle`); a blend or a composition of others is a static named for it
  (`Vector3.lerp(a, b, amount, ?out)`, `Matrix4.compose(first, second, ?out)`). `toX(?out)` converts one into another kind
  (`rotation.toMatrix()`) and `computeX(?out)` derives a value from it (`transform.computeForward()`). A number it has is a property
  (`vector.length`).
- **A completion takes a lambda per outcome, success first,** and on a platform interface every one is required (`read(path,
  maxBytes, loaded, missing, failed)`): one of them is called once, on the main thread, never during the call; a cancelled request
  doesn't call any of them. A service above may declare the failure's lambda optional, logging what it was given with the path, so a
  failure is never silent. There isn't a result enum to switch on.
- **Kinds are classes.** A class contains only its kind's data; what acts on it is a method or a service that takes it.
  Reflection never locates anything at run time.
- **One concept, one name across types:** a sprite's part of its texture is its region everywhere (`regionX`, `regionWidth`), not a
  region here and a source there.
- **Adapter classes are `<Api><Interface>Adapter`**, words the API's name ends with and the interface's starts with written once
  (`WebAudioAdapter`, not `WebAudioAudioAdapter`); ARCHITECTURE.md has the directories, and `tools/check_adapters.py` checks both. A
  interface whose adapters differ only by the target they run on names the target instead of the API (`BrowserFileSystemAdapter`,
  `NativeFileSystemAdapter`), since that is what a reader selects it by.
- **An adapter's constructor doesn't accept any argument, or accepts one `<Adapter>Options`:** a `@:structInit` class beside it, so every
  value is named at the call (`new NativeFileSystemAdapter({directory: path, readOnly: true})`). A value it must have is a field without
  a default; one it may have declares its default in the field. A choice is an enum (`{graphics: Gl}`), never a `Bool` whose `false`
  means the other one. The compiler refuses a field the class doesn't have, so a guessed setting fails to build rather than being
  ignored; for the same reason, every field takes effect whatever the others are set to. `tools/check_adapters.py` checks the shape and
  the name.
- **An argument or option is named for what it's used for** when that's more than its type states: `ManifestCacheOptions`' `shipped`
  is the `IFileSystem`s a file may be read from in place of a download. One that is simply the interface retains the interface's name
  (`system`, `events`, `ServerSource`'s `http`).
- **A directory is a directory,** as Haxe's standard library names it (`FileSystem.readDirectory`, `Path.directory`) and as programming
  APIs generally do: in names, doc comments and docs, never "folder" (the desktop's word) or "dir" (an abbreviation):
  `getApplicationDirectory`, `assetDirectory`. Only a third party's own name retains its word.
- **2D and 3D are named apart:** a type of one kind ends in its kind, whether or not the other kind has a counterpart yet (`Aabb2d` and
  `Aabb3d`, and as much `Ray3d`, `Camera2d`), so a name's kind is never guessed, and a counterpart arriving later doesn't rename
  anything. That applies to a type that belongs to one of a kind, and to a family named by a file of one kind. The kind always ends the
  name, a name built on another type's included: `AnimationTrack3d` and `TextureRegion2d`, as Godot writes `MeshInstance3D` and Unity
  `RaycastHit2D`. An array of 2D textures is the recorded exception: it is a `Texture2dArray`, as GLSL (`sampler2DArray`), WebGL
  (`TEXTURE_2D_ARRAY`), Godot and Unity spell it. A name whose word already states its kind drops the ending: `Quaternion`, `Frustum`,
  `CubeTexture`, `HemisphereLight`, `RectanglePacker`. The word has to state it, not merely be read so usually. A vector or a matrix is named for its size, as raylib, three.js, Godot and Unity name them:
  `Vector2` and `Vector3` count components, `Matrix3` and `Matrix4` rows. Only what covers both kinds, or isn't of either kind, retains a
  plain name: a file format, a type both kinds use, which is neutral and lives outside them in the package of its own domain. A font,
  its glyphs and laid-out text are drawn in 2D and on a surface in 3D alike (`FontData`, `Glyph`, `TextLayout`, `GpuFont`), and a
  model, the data read from a model file, is plain too (`ModelData`, `GpuModel`): a kind on it would be read as the kind
  of its images. An engine's model placed in a scene is of a kind (Gyre's `Model3d`). A service is named for its field, plural, without
  a kind (`Models`, `Fonts`). A call that loads a resource is `load` with the type's whole name
  (`loadModelData`, `loadFontData`). `tools/check_names.py` checks it, its lists of the plain ones each giving the reason.
- **A resource's contents in memory are its `Data` (the stage rule):** the type a helix-services loader returns is the service's name
  in the singular with `Data` after it, without a kind: `ImageData`, `FontData`, `ModelData`, `AudioData`. `Data` marks the stage in
  memory: a resource's contents, decoded from a file or generated, before anything is prepared for the GPU or placed in a scene. A
  resource of that stage that a scene places is named so too (`MeshData`, which Gyre's `Mesh3d` draws). What the data contains
  otherwise is named for itself (`Skeleton3d`, `Animation3d`, `Glyph`, `Kerning`), and so is one playing of a sound
  (`Voice`). The GPU's copy of a type that also exists in memory has the prefix `Gpu` (`GpuFont`, `GpuModel`, `GpuMesh`). A type that
  exists on the GPU alone doesn't have the prefix (`Texture2d`, `Shader`). Two exceptions are recorded. A `Shader` is a compiled
  program, not a file's contents. An `AudioStream` is read from its file as it plays (`Audio.stream`), so it isn't in memory. The
  loaders' types are checked by `tools/check_names.py`.
- **Words are whole:** short forms (`Vec`, `Mat`, `Quat`, `Rect`, `Box` for a rectangle) aren't used. A box is 3D and a rectangle 2D. An
  axis-aligned box is an `Aabb2d` or an `Aabb3d`, an oriented one an `Obb2d` or an `Obb3d`. A name containing bounds states their shape
  where its type doesn't.
- **A member names the type it contains, returns or accepts by the type's whole name,** without its kind or its `Data` ending,
  whatever its owner is named (`meshHandle` of a `MeshData`, `modelHandle` of a `ModelData`): Gyre's `Animator3d.animationLayers` and
  `createAnimationLayer` (`AnimationLayer3d`), `AnimationData.findAnimation` (`Animation3d`). A member's name is read apart from its
  owner, in a doc, a search or an error, so `layers` would be read as a scene's `SceneLayer3d`s, and `find` doesn't state what it locates.
  The name is then derived from the type alone. A call that loads or creates a resource retains the whole name, `Data` included
  (`loadModelData`, `createMeshData`).
- **A method computing a value object takes an optional out last and returns the result:** `node.computeBounds()` creates new bounds,
  `node.computeBounds(scratch)` populates scratch and returns it, null meaning there aren't any bounds, not a Bool beside the out. Given
  an out, it doesn't allocate anything, so per-frame code can call it freely; without one it allocates exactly the result. Haxe skips an
  optional argument a value doesn't fit, so an out can follow another optional one unsaid.
- **A package is named for what it contains: plural when it contains many things of one kind, each a peer; singular when it is one
  field.** Read aloud, "the ___ package contains…" decides it. Plural: `helix.platform.adapters` (one adapter per API),
  `helix.platform.tools`, `helix.platform.macros`. Singular: `helix.platform`, `helix.math`, `helix.log`, `helix.asset`, `helix.audio`,
  `helix.input`, as .NET's guidelines have it (`System.Collections`, `System.IO`). A package under a plural one is again named for
  itself. What a domain contains lives in its package, not the package of whoever uses it first.
- **A package's main type may share its name** (`helix.log.Log`), which .NET's guidelines avoid: in C# a namespace and a type are one
  set of names and can be mistaken for each other, but in Haxe a package is lowercase and a type capitalized, so they never can.
- **A type is named plural when it provides many of one kind, singular when it is one thing:** `Assets`, `Timers`; `Audio`, `Log`.
- **An exception type ends in `Exception`** and extends `haxe.Exception`: `GraphicsUnavailableException`, `CommandException`.
- **What owns something releases it with `dispose()`:** an object, a service or a cache, an interface's resource by kind
  (`IGraphics.disposeTexture`, `IAudio.disposeClip`), and the libraries' own C (`helix_dispose`), as .NET, OpenFL, Lime and Heaps name
  it. A member is never named `destroy`, `cleanup` or `shutdown`. `close` is retained where `open` is its pair (`IWindow.close`, a
  device's `helix_audio_open` and `helix_audio_close`); a third party's names (`sg_shutdown`, `SDL_DestroyGPUDevice`) stay theirs.
- **Capitals:** a name is upper camel case (a type) or lower camel case (a member), and every part of it is written as a word, its
  first letter alone a capital: an acronym, an abbreviation, a product name, and the kinds `2d` and `3d` (`Ray3d`, `Camera2d`,
  `Texture2d`), as Haxe's standard library writes acronyms (`haxe.Json`, `haxe.Http`, `Xml`, `Utf8`, `Md5`): `Ui`, `Gpu`, `Url`, `Html`,
  `id`, `Sdl3`, `Dom`, `WebGl2`, `IndexedDb`. Length doesn't decide it and a name is never an exception, so any name can be written
  without looking it up. Prose retains its own spelling: 2D, 3D, and a product's (WebGL2, IndexedDB, SDL3, Box2D). A familiar API's own
  names retain its spelling (raylib's `GetFPS`, `GetCollisionRec`, `Camera3D`). Names it lacks follow the rule, and its names never
  receive a second spelling. helix-raylib writes `2D` and `3D` as raylib does in its own names too, so its `LoadEmitter3D` reads as
  raylib's `BeginMode3D` does. A library's type used there retains the library's spelling (`Ray3d`).

## Units

One unit per kind of value across the API, so a value never has to be converted at a call:

- **Angles are radians.** A positive angle turns from +x toward +y: clockwise on screen in 2D, where y grows downward. 3D is
  right-handed with +y up.
- **Time is seconds**, as a `Float`, from the platform's monotonic clock (`ISystem.getTime`). A value in another unit states its unit in
  its name (`budgetMs`) or, where the name can't, in its doc comment.
- **Colors are `0xAARRGGBB`** integers, alpha in the top byte, as Haxe's libraries write them and as an editor's color picker reads a
  literal; `helix.math.Color` reads and sets their channels, and mixes, blends and converts them. Text writes a color the CSS way, `#RRGGBB` or `#RRGGBBAA`, converted
  by `Color.fromRgba` and `toRgba`.
- **A simulation that must play alike on every target** (a replay, lockstep, physics) takes its trigonometry from `helix.math.Trig`,
  never `Math`'s `sin`, `cos`, `tan`, `atan2`, `asin`, `acos`, `exp` or `log`, which differ in the last bit between the browser and
  native. Arithmetic, `sqrt`, `floor` and `pow` agree. Drawing may use `Math`.
- **Positions and sizes name their space** in the doc comment: framebuffer pixels (`IWindow`'s framebuffer size, the pointer), logical
  pixels (the window), or world units (a camera's).

## Layout and documentation

Code is written to be read, by people and agents, not packed.

- **Formatted by the tool, not by hand.** Haxe source is laid out by haxe-formatter (`formatter` on lib.haxe.org) with the repository's
  `hxformat.json`: one statement per line, indented blocks. Formatting is checked with the other checks, so dense one-line classes and
  functions don't reappear.
- **Every public type and member has a doc comment** (`/** ... */`), written as reference documentation. Private code receives a comment
  where the reason isn't plain from the code.
- **Doc comments follow C#'s XML documentation conventions, in Haxe's tag syntax.** The structure and the voice are C#'s; the tags are
  the Javadoc-style ones dox and `tools/gen_apidoc.py` read:

  | C# | Here |
  |---|---|
  | `<summary>` | the first paragraph |
  | `<param name="x">` | `@param x` |
  | `<returns>` | `@return` |
  | `<value>` (a property) | the first line |
  | `<remarks>` | the paragraphs after the tags |
  | `<example>` | a fenced code block in the remarks |
  | `<exception>` | `@throws` |
  | `<see cref="X"/>` | `` `X` `` |

  - **The summary** is one sentence, standing alone (completion and the reference's index display it alone). A method starts with a
    third-person verb: "Returns ...", "Sets ...", "Locates ...", "Adds ...". A property: "Gets or sets the ...", "Gets the ..." when
    read-only, "Gets or sets a value indicating whether ..." for a Bool; its unit, range and default follow. A class: "Represents a
    ...", or "Provides ...". An interface: "Defines ...". An enum: "Specifies ...".
  - **The parameters and the return** come last in the source, after the remarks (Javadoc's order: dox reads a tag's text up to the
    next tag, so text after a tag would be taken as its), one per line, in order; the reference renders them under the summary. A
    parameter is a noun phrase: "The x coordinate, in framebuffer pixels from the left." An optional parameter starts "Optional." A
    return: "The node, or null if there isn't one."; a method that can refuse: "False when ...". A property doesn't have either.
  - **The remarks** are plain paragraphs, impersonal, present tense: how it is used (a class: the sequence of calls), what is skipped
    or ignored, what state it reads, limits, and a fenced example where a call's shape isn't obvious from its signature. A fact that
    changes what the reader does belongs here ("A browser doesn't play sound until the player has pressed a key."); the design's reasons,
    its history and comparisons to other frameworks don't (DECISIONS contains those).
  - **A doc comment is a lookup, not a chapter.** Its reader, a developer or an agent, lands on it by name and reads it once, and an
    agent pays again for every line it retains after, so:
    - The summary contains the decision: what the member does, in one sentence. An `...Async` member's starts "Asynchronously
      ...", as .NET's do, and when and with what its callback is called belongs on the callback's `@param` line.
    - What to call instead when this member isn't it follows as a sentence of its own, "See `X` for performing Y.", Y what X
      performs, as a gerund or a "whether" clause so it can't read as this member's result, never a clause after a colon or comma
      (`LoadCompiledShaderAsync`: "See `LoadCompiledShaderFromMemory` for creating one from compiled data in memory.").
    - The remarks are short paragraphs, one fact each, the one most callers need first. A fact is cause then effect, in the order it
      happens: "In a page, a file that hasn't been saved yet is requested from the server, and a 404 is logged in the browser's console
      before `failed` is called", not "a file nobody saved yet is asked of the server, which logs a 404".
    - **The passive voice, as in engineering writing.** A fact is stated by what is done to its subject ("the file is requested", "a
      404 is logged"), not with the call, the library or a tool as an actor. The summary retains its third-person verb ("Returns ...").
    - **Prose is updated as its file is edited.** The tree isn't swept for a new wording rule. When a file is edited, its prose (doc
      comments, comments, Markdown, messages) is brought to the current rules in the same commit, each sentence's meaning retained. A remark about the member itself is a fragment as the summary is, the member its implied subject, without a
      pronoun ("Refused in a page.", "Written through `SaveFileTextAsync`."), as .NET's are; "it" names something else in the sentence,
      never the member. What a member reads from the application's data is listed, not described around.
    - What is true of the application's own files (an asset's bone names, where a model is authored) is the application's spec's, not the
      API's. A comment that requires a second screen is two members' or a guide's.
    - **A long explanation is a guide's, not the README's.** A guide is a file of the library's for one subject, beside its README and named for
      it (`SHADERS.md`), in short parts under headings. The README states what the library is and what exists, and lists the guides.
    - **Every thing is named.** In a sentence with two or more things, each is named, never "it": "A physical gamepad plugged into
      the virtual gamepad's slot replaces the virtual gamepad." A part of the member is "the knob", not "its knob".
    - **What happens, not what doesn't.** A sentence states what happens to what's there: "A touch within a blocked bound is
      considered a mouse click", not "a finger there takes no stick". "Nothing" is never a subject, and a sentence never describes a
      call that doesn't change anything.
    - **A note is in italics.** A fact the reader could miss and has to act on starts "Note that" and is set in italics,
      `_Note that ..._`, a code block it introduces after it. `tools/check_docs.py` checks it.
    - **Provided, accepts and returns, never give or take.** Give and take read as borrowing or a transfer. An argument is
      "provided" ("when provided", not "when given"), a member "accepts" a value (not "takes"), a call "returns" or "produces" a
      result (not "gives"), a value is "read" or "used" from somewhere (not "taken"), and a step "lasts" or "needs" a frame (not
      "takes"). This applies to `//` comments, messages and test names too, but not to raylib's own log text. `tools/check_docs.py`
      checks it.
    - **Application, never program.** What a developer builds on helix is an "application". "Program" is only a GPU program, a
      shader program, which is a program and keeps the word. This applies to prose, messages and identifiers alike
      (`getApplicationDirectory`).
    - **Not-negation, never no-negation.** A negative sentence negates its verb: "doesn't emit anything", not "emits nothing";
      "doesn't allocate", not "allocates nothing"; "isn't called", not "nothing calls it".
    - **Latinate verbs, not Germanic ones.** A sentence uses the precise verb for what a call or a tool does, not a general
      Germanic verb used as if the API were a person: "creates" (not "makes"), "requests" (not "asks for"), "retains" (not
      "keeps"), "discards" (not "throws away"), "contains" (not "holds"). The rule on give and take above is one case of it. A
      property summary's "Gets" stays: it names the property's `get` accessor.
    - `tools/check_docs.py` checks the last two in the libraries' and engines' Haxe source, and lists what it leaves out: raylib's
      own text, identifiers, file names, code, and the domain terms it names (a body put to sleep, picking, the hold gesture). A
      key, button, stick or device a person holds is "held", which is literal: a key held down, a finger holding a stick.
    - **One word for one thing, the API's own.** `blockedBounds` is "the blocked bounds" throughout, never also a box, a rectangle
      or an area. A side effect states what changes ("The zone follows changes to this rectangle's fields"), not a "so" clause.
    - **Whole clauses, never an ellipsis.** A clause states its subject, verb and object, not a word standing for a phrase said
      before it: "as long as only one animation's name ends that way", not "when no other animation's is"; "as a model locates an
      animation", not "as a model does". A sentence ends on what it states, never on "is", "does" or a possessive.

    Sample, `LoadCompiledShaderAsync`, where the summary names the call it replaces and the member a reader may require instead, the
    first paragraph is what every caller does, and the example is the build step's shape:

        /** Asynchronously loads a shader compiled ahead of time by `CompileShaderFile`, replacing raylib's `LoadShader`. See
            `LoadCompiledShaderFromMemory` for creating one from compiled data in memory.

            Its stages are raylib's GLSL (`#version 330`), and may include helix-raylib's shader includes, such as
            `<helix/raylib/shaders/skinning.glsl>`. Compile each shader with a line in the build's hxml:

            ```hxml
            --macro helix.raylib.Raylib.CompileShaderFile("shaders/glow.vs", "shaders/glow.fs", "web/glow.shader")
            ```

            @param compiledShaderFileName  The compiled shader's file.
            @param loaded  Receives the shader.
            @param failed  Optional. Receives why it couldn't be loaded; when omitted, it is logged. */
  - **Standard words.** Never "you", and never people: not "the player", "the user" or "nobody", but what happens (a key press, click
    or tap; permission the browser requests; a file not yet saved; a size the window may have). "Optional", "provided", "omitted", "receives", "defaults to", "must be", "skipped", "ignored",
    "clamped to", "unchanged", "local units", "its subtree": not "when given", "left out", "held to", "says", "as it was", "the node's
    own units", "what's under it".
  - **Sample**, `IFileSystem.read`:

        /** Reads a whole file.

            @param path  The file's path under the root.
            @param maxBytes  The largest file to read; a larger one fails.
            @param loaded  Receives the file's bytes.
            @param missing  Called when there isn't a file at the path.
            @param failed  Receives why it can't be read.
            @return  The abort: the callbacks aren't called after it. */

  `tools/gen_apidoc.py` renders the tags as a list under the summary, the remarks after. CONTRIBUTING.md states when the formatter,
  `check_docs`, `check_types` and `gen_apidoc` run.
- **Generated API documentation.** The doc comments are the API reference: dox (`dox` on lib.haxe.org) generates it from them, so what
  a developer or an agent reads is what the code states; each library's `api/` contains the same as Markdown, a page for each type
  (`api/Model3d.md`; helix-raylib's a page for each of raylib's modules) and `api/README.md` its index, committed and checked by
  `gen_apidoc --check`, so it moves with the library. A library's `llms.txt`, its short summary for agents (llmstxt.org), writes each
  signature as the reference does and links pages that exist, and is compared with the reference by `gen_apidoc --check`. Gyre's
  `llms.txt` is an index: where to start, how a task is done, and a line for each type linking its page, which `gen_apidoc --check` requires.
  Two files beside it are generated: `llms-medium.txt`, it with the guides, and `llms-full.txt`, it with every page.
- **A departure from raylib is addressed where it's encountered.** A refused call names its replacement. The replacement's doc explains
  how to use it, build step included. An extra without a raylib counterpart is named in the doc of the raylib call it extends. A pointer
  added to an existing doc rewrites the sentence it qualifies ("A free finger (`EnableVirtualGamepad`) down counts as the left button").
  Every name a doc gives is in the reference, or follows its owner (raylib's `LoadOBJ`, MTL's `Kd`). `gen_apidoc` fails on one that
  isn't.
- **Each library's reference contains what its own users write against, and only that.** A developer or an agent given only the reference
  and a hello world should be able to build any application, and not be deterred by machinery. Haxe doesn't have internal, so what
  another package of a library must reach is public, and the library's own is marked:
  - helix-platform's users are applications and engines built on it: they construct its adapters and call its interfaces
    (`WebGl2GraphicsAdapter`, `IGraphics`, `IFileSystem`), so those and the types they take are shown, and only its C bridges
    (`internal/`) and shared helpers (`adapters/shared/`) are marked; `tools/check_adapters.py` enforces both.
  - **A type a library's users never create, name, set or receive back** is marked `@:noCompletion`: out of the language server's
    completion and out of the reference (dox and `tools/gen_apidoc.py` skip it). It still compiles when named.
  - **A class only the library calls** also takes `@:allow(helix)` and omits `public` from its members, so a user can't call it at all; a
    member implementing an interface stays public, as Haxe requires. Tests and tools outside `helix` indicate it with `@:access(helix)`
    on their classes.
  - **A member only the library uses, on a type its users do use**, is marked `@:noCompletion` itself.
  - **A type a user meets is shown, however internal it looks:** what a load returns, what a callback is passed, what a user overrides,
    a base used through its subclasses.
  - **A shown type is a file of its own**, so a user imports it by the path the reference gives: Haxe locates a type in another type's
    file only through that file's module, which is never guessed. A family receives a package; a hidden helper may share its user's file.
  - **Checked:** `gen_apidoc` fails when a shown type is in another type's file, and when a shown member's signature names a hidden type,
    but for an optional argument a user omits; `check_adapters` requires the marks on the platform's bridges and helpers and their
    absence on its interfaces and adapters. A new type is marked when it's added; when unsure, consider whether a user would name it.

## Examples

- An example presents one thing with its library alone, on both targets, from hxml files beside it. Work that an application would
  otherwise repeat belongs in a library; an example that has to perform it by hand states so in its comment.
- Every helix-raylib extra has an example under `engines/raylib/examples/extras/<extra>`, checked natively and in a page.
- Every application's build names it: `-D helix-company=helix -D helix-product=<library>-<example>`, so two applications never share
  their saves.
- An example declares each adapter with its interface's type, named for what the application uses it for: `var httpClient:IHttp = new
  HaxeHttpAdapter();`, `var shipped:IFileSystem = new NativeFileSystemAdapter({...})`, so a reader observes the adapter, the interface
  and its use on one line.
