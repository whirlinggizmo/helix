# Recast

[Back to the library](README.md)

*class* in [`libs/recast/src/helix/recast/Recast.hx`](../src/helix/recast/Recast.hx), `import helix.recast.Recast;`

Provides the Recast and Detour module: loading it, once, before a `NavigationMeshData` is created.

```haxe
import helix.recast.*;

Recast.loadAsync(() -> {
	var data = NavigationMeshData.fromTriangles(positions, indices, {radius: 0.35, height: 1.8});
});
```

In a page the module is `recast.wasm`, which the build copies beside the page with a line in its hxml:

```hxml
--macro helix.recast.Recast.copyWasm("web")
```

```haxe
static var loaded(default, null):Bool
static function loadAsync(done:() -> Void, ?failed:(reason:String) -> Void, ?url:String):Void
static macro function copyWasm(directory:String):Void
```

- `loaded`: Gets a value indicating whether the module is loaded.
- `loadAsync`: Loads the module.
  - `done`: Called when the module is ready, at once when it was loaded before.
  - `failed`: Called with the reason when the module can't be loaded. Without it, the reason is thrown.
  - `url`: The module's URL in a page, or its path in Node: `recast.wasm` by default. Ignored natively.

  Natively it is compiled into the application, and `done` is called before this returns. In a page `recast.wasm` is fetched, and `done` is called once it executes.
- `copyWasm`: Copies the module (`recast.wasm`) into a page's directory as the application builds: a build macro, called from the build's hxml. Skipped natively, where Recast is compiled into the application.
  - `directory`: The page's directory, relative to the build's working directory.
