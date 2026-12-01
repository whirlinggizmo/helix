package helix.platform.adapters.filesystem.browser;

import haxe.io.Bytes;
import helix.platform.IFileSystem;
import helix.platform.FilePath;

/** Provides `IFileSystem` in a page: Files in an IndexedDB database, each a Blob keyed by its path that stores when it was written, and
	a located file a Blob's URL, released by revoking it.

	A directory is the paths that start with its name and a `/`. Operations requested before the database opens wait for it. */
class BrowserFileSystemAdapter implements IFileSystem {
	var name:String;
	var db:Dynamic;
	var error:Null<String>;
	var ready = false;
	var waiting:Array<Void->Void> = [];

	/** Opens an IndexedDB database, creating it if required; operations fail if it can't open.

		@param options  The database's name. */
	public function new(options:BrowserFileSystemAdapterOptions) {
		name = options.name;
		function opened():Void {
			ready = true;
			for (w in waiting)
				w();
			waiting = [];
		}
		try {
			var open = js.Browser.window.indexedDB.open(name, 1);
			open.onupgradeneeded = _ -> {
				db = open.result;
				db.createObjectStore("files");
			};
			open.onsuccess = _ -> {
				db = open.result;
				opened();
			};
			open.onerror = _ -> {
				error = Std.string(open.error);
				opened();
			};
		} catch (e:Dynamic) {
			error = Std.string(e);
			ready = true;
		}
	}

	public var root(get, never):String;

	function get_root():String
		return name;

	public var canWrite(get, never):Bool;

	function get_canWrite():Bool
		return true;

	// Executes operation in a transaction of mode once the database is open, then delivers its value; failed for a failure, or an
	// invalid path when one is provided. Never delivers during the call, or after the abort it returns.
	function transact(path:Null<String>, mode:String, operation:Dynamic->Dynamic, answer:Dynamic->Void, failed:String->Void):Void->Void {
		var aborted = false;
		function fail(message:String):Void
			if (!aborted)
				failed(message);
		function begin():Void {
			if (aborted)
				return;
			if (error != null || path != null && !FilePath.isValid(path)) {
				var message = error != null ? error : FilePath.whyInvalid(path);
				js.Browser.window.setTimeout(() -> fail(message), 0);
				return;
			}
			try {
				var tx:Dynamic = db.transaction(["files"], mode),
					task:Dynamic = operation(tx.objectStore("files")),
					value:Dynamic = null;
				task.onsuccess = _ -> value = task.result;
				tx.oncomplete = _ -> if (!aborted) answer(value);
				tx.onerror = _ -> fail(Std.string(tx.error));
				tx.onabort = _ -> fail("Transaction aborted");
			} catch (e:Dynamic) {
				var message = Std.string(e);
				js.Browser.window.setTimeout(() -> fail(message), 0);
			}
		}
		if (ready)
			begin();
		else
			waiting.push(begin);
		return () -> aborted = true;
	}

	public function read(path:String, maxBytes:Int, loaded:Bytes->Void, missing:Void->Void, failed:String->Void):Void->Void {
		var aborted = false;
		var abort = transact(path, "readonly", files -> files.get(path), value -> {
			if (value == null)
				missing();
			else if (value.size > maxBytes)
				failed("File exceeds byte limit");
			else
				value.arrayBuffer().then(data -> {
					if (!aborted)
						loaded(Bytes.ofData(data));
					return null;
				}, e -> {
					if (!aborted)
						failed(Std.string(e));
					return null;
				});
		}, failed);
		return () -> {
			aborted = true;
			abort();
		};
	}

	public function write(path:String, bytes:Bytes, written:Void->Void, failed:String->Void):Void {
		// A File stores its write time (lastModified, now by default) beside its bytes.
		var file = new js.html.File([new js.lib.Uint8Array(bytes.getData(), 0, bytes.length)], haxe.io.Path.withoutDirectory(path));
		transact(path, "readwrite", files -> files.put(file, path), _ -> written(), failed);
	}

	public function deleteFile(path:String, deleted:Void->Void, failed:String->Void):Void
		transact(path, "readwrite", files -> files.delete(path), _ -> deleted(), failed);

	public function deleteFiles(deleted:Void->Void, failed:String->Void):Void
		transact(null, "readwrite", files -> files.clear(), _ -> deleted(), failed);

	public function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:Void->Void, failed:String->Void):Void
		transact(path, "readonly", files -> files.get(path), value -> {
			if (value == null)
				missing();
			else {
				// A Blob stored before Files were doesn't have a write time.
				var modified:Null<Float> = value.lastModified;
				found(value.size, modified == null ? 0 : modified / 1000);
			}
		}, failed);

	public function list(directory:String, listed:Array<String>->Void, missing:Void->Void, failed:String->Void):Void {
		// Every key under the directory: from its prefix to that prefix followed by the highest character.
		var prefix = directory == "" ? "" : directory + "/";
		var range:Dynamic = directory == "" ? js.Lib.undefined : js.Syntax.code("IDBKeyRange.bound({0}, {1})", prefix, prefix + "\u{FFFF}");
		transact(directory == "" ? null : directory, "readonly", files -> files.getAllKeys(range), keys -> {
			var names:Array<String> = [];
			for (key in (keys : Array<String>)) {
				var rest = key.substr(prefix.length),
					slash = rest.indexOf("/");
				var name = slash < 0 ? rest : rest.substr(0, slash + 1);
				if (names.length == 0 || names[names.length - 1] != name)
					names.push(name);
			}
			if (names.length == 0 && directory != "")
				missing();
			else
				listed(names);
		}, failed);
	}

	public function locate(path:String, located:(location:String, release:Void->Void) -> Void, missing:Void->Void, failed:String->Void):Void
		transact(path, "readonly", files -> files.get(path), value -> {
			if (value == null)
				missing();
			else {
				var url = js.html.URL.createObjectURL(value);
				located(url, () -> js.html.URL.revokeObjectURL(url));
			}
		}, failed);

	/** Doesn't do anything: IndexedDB's callbacks already execute on the main thread. */
	public function poll():Void {}

	public function dispose():Void
		if (db != null)
			db.close();
}
