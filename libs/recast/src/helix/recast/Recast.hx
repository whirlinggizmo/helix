package helix.recast;

/** Provides the Recast and Detour module: loading it, once, before a `NavigationMeshData` is created.

	```haxe
	import helix.recast.*;

	Recast.loadAsync(() -> {
		var data = NavigationMeshData.fromTriangles(positions, indices, {radius: 0.35, height: 1.8});
	});
	```

	In a page the module is `recast.wasm`, which the build copies beside the page with a line in its hxml:

	```hxml
	--macro helix.recast.Recast.copyWasm("web")
	``` */
class Recast {
	#if !macro
	/** Gets a value indicating whether the module is loaded. */
	public static var loaded(default, null):Bool = false;

	/** Loads the module.

		Natively it is compiled into the application, and `done` is called before this returns. In a page `recast.wasm` is fetched, and
		`done` is called once it executes.

		@param done  Called when the module is ready, at once when it was loaded before.
		@param failed  Called with the reason when the module can't be loaded. Without it, the reason is thrown.
		@param url  The module's URL in a page, or its path in Node: `recast.wasm` by default. Ignored natively. */
	public static function loadAsync(done:() -> Void, ?failed:(reason:String) -> Void, ?url:String):Void {
		if (loaded) {
			done();
			return;
		}
		#if js
		// Every request during the load waits for that load.
		waiting.push({done: done, failed: failed});
		if (waiting.length > 1)
			return;
		var address = url == null ? "recast.wasm" : url;
		var instantiate = (bytes:js.lib.ArrayBuffer) -> {
			js.lib.WebAssembly.instantiate(bytes, {env: {emscripten_notify_memory_growth: (index:Int) -> {}}}).then(result -> {
				var exports:Dynamic = result.instance.exports;
				js.Syntax.code("globalThis.helixRecast = {0}", exports);
				exports._initialize();
				loaded = true;
				for (request in waiting.splice(0, waiting.length))
					request.done();
			}, error -> fail('$address couldn\'t be executed: $error'));
		};
		if (js.Syntax.code("typeof process !== 'undefined' && process.versions != null && process.versions.node != null")) {
			var bytes:Dynamic = null;
			try {
				bytes = js.Syntax.code("require('fs').readFileSync({0})", address);
			} catch (error:Dynamic) {
				fail('$address couldn\'t be read: $error');
				return;
			}
			instantiate(js.Syntax.code("{0}.buffer.slice({0}.byteOffset, {0}.byteOffset + {0}.byteLength)", bytes));
		} else
			js.Browser.window.fetch(address).then(response -> {
				if (!response.ok)
					fail('$address couldn\'t be fetched: ${response.status}');
				else
					response.arrayBuffer().then(instantiate);
			}, error -> fail('$address couldn\'t be fetched: $error'));
		#else
		loaded = true;
		done();
		#end
	}

	#if js
	static final waiting:Array<{done:() -> Void, failed:Null<(reason:String) -> Void>}> = [];

	// Reports the failure to the requests that wait: a request after this loads the module again.
	static function fail(reason:String):Void {
		var unanswered = false;
		for (request in waiting.splice(0, waiting.length))
			if (request.failed != null)
				request.failed(reason);
			else
				unanswered = true;
		if (unanswered)
			throw reason;
	}
	#end
	#end

	/** Copies the module (`recast.wasm`) into a page's directory as the application builds: a build macro, called from the build's hxml.
		Skipped natively, where Recast is compiled into the application.

		@param directory  The page's directory, relative to the build's working directory. */
	public static macro function copyWasm(directory:String):haxe.macro.Expr {
		#if macro
		var source = haxe.io.Path.join([
			haxe.io.Path.directory(haxe.macro.Context.resolvePath("helix/recast/Recast.hx")),
			"../../../wasm/recast.wasm"
		]);
		if (haxe.macro.Context.defined("js")) {
			sys.FileSystem.createDirectory(directory);
			sys.io.File.copy(sys.FileSystem.absolutePath(source), haxe.io.Path.join([directory, "recast.wasm"]));
		}
		#end
		return macro null;
	}
}
