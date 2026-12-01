package helix.services.assets;

import haxe.io.Bytes;

/** Doesn't retain anything between runs. Each file is downloaded once a run and stored in memory. It is meant for development.

	Its downloads bypass the HTTP caches, so a run receives the server's files as they are now. */
class MemoryCache extends AssetCache {
	// This run's files, by server and path.
	final held = new Map<String, Bytes>();

	/** Creates the cache. */
	public function new() {
		super();
		pastHttpCaches = true;
		keepsFiles = false;
	}

	function decide(server:ServerSource, path:String, request:AssetRequest, decided:CacheDecision->Void):Void {
		var bytes = held.get(key(server, path));
		request.later(() -> decided(bytes != null ? InMemory(bytes) : Download(null, null, false)));
	}

	function readCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, loaded:Bytes->Void, gone:Void->Void):Void
		request.later(gone);

	function locateCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, located:(String, Void->Void) -> Void, gone:Void->Void,
			failed:String->Void):Void
		request.later(gone);

	function store(server:ServerSource, path:String, bytes:Bytes, record:CopyRecord, replacing:Bool, stored:Void->Void, failed:String->Void):Void {
		held.set(key(server, path), bytes);
		stored();
	}

	function renew(server:ServerSource, path:String, record:CopyRecord):Void {}

	function forget(server:ServerSource, path:String, forgotten:Void->Void, failed:String->Void):Void {
		held.remove(key(server, path));
		forgotten();
	}

	function listCopies(server:ServerSource, directory:String, listed:Array<String>->Void, failed:String->Void):Void {
		var start = server.directory + "/" + (directory == "" ? "" : directory + "/");
		listed([
			for (k in held.keys())
				if (StringTools.startsWith(k, start)) k.substr(server.directory.length + 1)
		]);
	}

	function clearCopies(server:ServerSource, cleared:Void->Void, failed:String->Void):Void {
		for (k in [for (k in held.keys()) k])
			if (StringTools.startsWith(k, server.directory + "/"))
				held.remove(k);
		cleared();
	}

	static function key(server:ServerSource, path:String):String
		return server.directory + "/" + path;
}
