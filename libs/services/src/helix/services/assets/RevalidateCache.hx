package helix.services.assets;

import haxe.io.Bytes;
import helix.platform.IFileSystem;

/** Uses a copy without querying the server while the server's Cache-Control states it is fresh, and queries the server about any other
	copy.

	A copy is identified by the server's ETag and Last-Modified. An unchanged file retains its copy, a changed one replaces it, and a file
	the server reports as missing (4xx) removes it. When the server doesn't respond, the copy is used. Files aren't hashed. */
class RevalidateCache extends AssetCache {
	final copies:StoredCopies;

	/** Creates the cache over a file system used for this cache alone, which `Assets.clearCache` empties.

		@param fileSystem  Where copies are stored: natively a `NativeFileSystemAdapter` over `ISystem.getCacheDirectory()`, in a page a
			`BrowserFileSystemAdapter` named by it. */
	public function new(fileSystem:IFileSystem) {
		super();
		copies = new StoredCopies(fileSystem);
	}

	function decide(server:ServerSource, path:String, request:AssetRequest, decided:CacheDecision->Void):Void
		copies.decide(server, path, request, false, decided);

	function readCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, loaded:Bytes->Void, gone:Void->Void):Void
		copies.readCopy(server, path, request, record, loaded, gone);

	function locateCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, located:(String, Void->Void) -> Void, gone:Void->Void,
			failed:String->Void):Void
		copies.locateCopy(server, path, request, record, located, gone, failed);

	function store(server:ServerSource, path:String, bytes:Bytes, record:CopyRecord, replacing:Bool, stored:Void->Void, failed:String->Void):Void
		copies.store(server, path, bytes, record, replacing, stored, failed);

	function renew(server:ServerSource, path:String, record:CopyRecord):Void
		copies.writeRecord(server, path, record);

	function forget(server:ServerSource, path:String, forgotten:Void->Void, failed:String->Void):Void
		copies.forget(server, path, forgotten, failed);

	function listCopies(server:ServerSource, directory:String, listed:Array<String>->Void, failed:String->Void):Void
		copies.listServerCopies(server, directory, listed, failed);

	function clearCopies(server:ServerSource, cleared:Void->Void, failed:String->Void):Void
		copies.clearCopies(cleared, failed);
}
