# Shaders

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/Shaders.hx`](../src/helix/services/shaders/Shaders.hx), `import helix.services.shaders.Shaders;`

Provides shaders replaced in place when their files change, and shaders that are only files, through the assets.

A shader compiled into the application with `ShaderOptions.file` is watched (`watch`): each time the assets are notified that its file changed (`Assets.notifyChanged`), the new file replaces it in place. A shader isn't compiled while the application is running: the build compiled the file. An application that is only provided shaders as files (a mod's) loads them (`load`) and they are watched alike.

A replacement changes the shader's `source` and reflection and moves its `reloadCount`. Its handles and every `ShaderValues` created for it follow on their own. What was built on the GPU from it is its holder's: comparing `reloadCount` with the count it built at, the holder disposes its program (and the pipelines created with it, which `IGraphics.disposeShader` disposes) and builds again, as `ShaderPrograms` does. When a file doesn't read any longer, or contains a shader of another kind (one shader where variants were, or other features), the shader remains unchanged: its `reloadError` states why, and the log reports the failure with the path.

**Who wires it.** Files aren't watched on their own. The application wires its hot reloader to the assets, one line in a page's development build with hotreload-hx: `reloader.assetsChanged = urls -> for (url in urls) assets.notifyChanged(url);`. Only the assets' adapters are polled (the HTTP client and file systems the application already polls each frame): this doesn't have a `poll`.

**A release build** doesn't require a conditional. hotreload-hx's `Reloader` doesn't do anything outside a hot JS build (`-D hotreload`), on any target, so the line above compiles in a release build and links only that empty class; an application not using hotreload-hx exports a plain function the page's own development script calls with the changed paths. A release build doesn't write a file or notify the assets of anything, so a watch waits and doesn't cost anything.

**When a replacement happens.** A changed file is read when the assets deliver it, and stored: it replaces its shader at the next `prepareFrame`, which the application, or the renderer it draws through, calls at the frame's start, before `ShaderPrograms.prepareFrame` and before any values are written for the frame. So changes don't occur in the middle of a frame: values repack, handles move and pipelines are rebuilt at the same boundary. Then the shader's reload listeners (`Shader.reloadListeners`) are called; polling `reloadCount` isn't required. helix-draw and helix-raylib call both `prepareFrame`s inside their own frames.

```haxe
var shaders = new Shaders(assets);
var glow = Shader.compile("quad.vert", "glow.frag", {file: "shaders/glow.shader"});
shaders.watch(glow);
```

```haxe
function new(assets:Assets)
function prepareFrame():Void
function watch(shader:Shader):() -> Void
function watchVariants(variants:ShaderVariants):() -> Void
function load(path:String, loaded:Shader -> Void, ?failed:String -> Void):() -> Void
function loadVariants(path:String, loaded:ShaderVariants -> Void, ?failed:String -> Void):() -> Void
```

- `new`: Creates the shaders over the assets their files are read through.
  - `assets`: The assets.
- `prepareFrame`: Applies, at a frame's start, every replacement whose file has arrived since the last call, and calls their reload listeners. Before `ShaderPrograms.prepareFrame`, and before the frame's values are written.
- `watch`: Replaces a shader in place each time its file changes (at the `prepareFrame` after it arrives), until the returned function is called.
  - `shader`: A shader compiled with `ShaderOptions.file`.
  - returns: A function that stops watching it, the same for every call with the same shader (watching twice is watching once).
  - throws `String`: A shader compiled without `ShaderOptions.file` (`filePath` null), whatever the build.
- `watchVariants`: Replaces each variant in place each time their file changes, until the returned function is called.
  - `variants`: Variants compiled with `ShaderOptions.file`.
  - returns: A function that stops watching them, the same for every call with the same variants.
  - throws `String`: Variants compiled without `ShaderOptions.file`, whatever the build.
- `load`: Loads a shader that is only a file, written by a build's `ShaderOptions.file`, and watches it.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the shader.
  - `failed`: Optional. Receives why it couldn't be loaded or read. When omitted, the failure is logged.
  - returns: A function that aborts the load and stops watching; `loaded` and `failed` aren't called after it.

  One of `loaded` or `failed` is called once, at a later `poll` of the assets, never during this call.
- `loadVariants`: Loads variants that are only a file, and watches them.
  - `path`: The file, as the assets name it.
  - `loaded`: Receives the variants.
  - `failed`: Optional. Receives why they couldn't be loaded or read. When omitted, the failure is logged.
  - returns: A function that aborts the load and stops watching; `loaded` and `failed` aren't called after it.

  One of `loaded` or `failed` is called once, at a later `poll` of the assets, never during this call.
