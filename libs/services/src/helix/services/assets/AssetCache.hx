package helix.services.assets;

import haxe.io.Bytes;

/** Decides whether a server's stored copy of a file is current, and stores the copies. Construct one of its kinds. */
@:allow(helix.services.assets)
abstract class AssetCache {
	/** Whether downloads bypass the HTTP caches. */
	var pastHttpCaches = false;

	/** Whether copies are stored as files, located where they are stored; false stores them in memory. */
	var keepsFiles = true;

	/** Creates the cache, as one of its kinds. */
	function new() {}

	/** Decides what the server does for a path. */
	abstract function decide(server:ServerSource, path:String, request:AssetRequest, decided:CacheDecision->Void):Void;

	/** Reads the stored copy a record describes; `gone` is called, once the record and the bytes are deleted, when it isn't there
		whole. */
	abstract function readCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, loaded:Bytes->Void, gone:Void->Void):Void;

	/** Locates the stored copy a record describes; `gone` is called, once the record and the bytes are deleted, when it isn't there
		whole. */
	abstract function locateCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, located:(String, Void->Void) -> Void,
		gone:Void->Void, failed:String->Void):Void;

	/** Stores a downloaded file with its record: the old record deleted first when replacing, then the bytes written, then the record.
		`stored` is called once the bytes are written, `failed` when they can't be. */
	abstract function store(server:ServerSource, path:String, bytes:Bytes, record:CopyRecord, replacing:Bool, stored:Void->Void, failed:String->Void):Void;

	/** Writes a copy's record again, its copy unchanged (an answer of 304). */
	abstract function renew(server:ServerSource, path:String, record:CopyRecord):Void;

	/** Deletes a copy's record and then its bytes. */
	abstract function forget(server:ServerSource, path:String, forgotten:Void->Void, failed:String->Void):Void;

	/** Lists the paths of the server's copies under a directory, its subdirectories' too, from the server's root. */
	abstract function listCopies(server:ServerSource, directory:String, listed:Array<String>->Void, failed:String->Void):Void;

	/** Empties the copies, and discards what this run stores. */
	abstract function clearCopies(server:ServerSource, cleared:Void->Void, failed:String->Void):Void;

	/** Reports whether downloaded bytes have the label they were downloaded for, at the request's next poll. A cache that doesn't label
		reports true.

		@param bytes  The download.
		@param label  The label it was downloaded for.
		@param request  Its request, which the result waits on: when aborted, verified isn't called.
		@param verified  Receives whether they match. */
	function verify(bytes:Bytes, label:String, request:AssetRequest, verified:Bool->Void):Void
		request.later(() -> verified(true));
}
