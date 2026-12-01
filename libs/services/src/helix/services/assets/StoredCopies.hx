package helix.services.assets;

import haxe.Json;
import haxe.io.Bytes;
import helix.log.Log;
import helix.platform.IFileSystem;

/** Represents the copies a server's files are stored as in a file system, each with its record, which `RevalidateCache`, `TrustCache`
	and `ManifestCache` store their copies in.

	An application constructs one over a cache's file system to list or empty every server's copies without a server source, as a
	settings screen displaying the cache does. Several caches can store their copies in one file system, and emptying one empties them
	all.

	A server's copies are under a directory of its own: the bytes at `files/<path>`, the record at `records/<path>`, and the server's URL
	in `url`. The pair is updated in an order in which a record never resides beside bytes it doesn't describe: a replacement deletes the
	old record, writes the bytes, then writes the record; a removal deletes the record, then the bytes. A copy is read only with its
	record, and only when it has the record's byte count; otherwise both are deleted and the file is downloaded again. */
@:allow(helix.services.assets)
class StoredCopies {
	/** Gets the file system the copies are stored in. */
	public final fileSystem:IFileSystem;

	// The servers' directories whose URL is being written.
	final naming = new Map<String, Bool>();

	/** Creates the copies over a file system used for these copies alone.

		@param fileSystem  Where the copies are stored. */
	public function new(fileSystem:IFileSystem) {
		this.fileSystem = fileSystem;
	}

	/** Lists every server's copies under a directory, its subdirectories' too, whatever server sources use the file system now.

		It responds in the file system's polls.

		@param directory  The directory, from each server's root. "" lists every copy.
		@param listed  Receives the copies, sorted by path and then by URL. Each is its path from its server's root, and the URL it was
			downloaded from. The URL is the path alone when the server's URL isn't recorded.
		@param failed  Receives why the copies can't be listed. */
	public function listCopies(directory:String, listed:Array<{path:String, url:String}>->Void, failed:String->Void):Void {
		var copies:Array<{path:String, url:String}> = [], left = 1, failure:Null<String> = null;
		function one()
			if (--left == 0) {
				copies.sort((a, b) -> a.path != b.path ? Reflect.compare(a.path, b.path) : Reflect.compare(a.url, b.url));
				failure == null ? listed(copies) : failed(failure);
			}
		function fail(message:String) {
			if (failure == null)
				failure = message;
			one();
		}
		fileSystem.list("", names -> {
			for (name in names)
				if (StringTools.startsWith(name, "server-") && StringTools.endsWith(name, "/")) {
					var server = name.substr(0, name.length - 1);
					function walk(url:String)
						listUnder('$server/files', directory, paths -> {
							for (path in paths)
								copies.push({path: path, url: url + path});
							one();
						}, fail);
					left++;
					fileSystem.read('$server/url', 1 << 16, bytes -> walk(bytes.toString()), () -> walk(""), _ -> walk(""));
				}
			one();
		}, one, fail);
	}

	/** Deletes every server's copies and records.

		It responds in the file system's polls.

		@param cleared  Called once the file system is empty.
		@param failed  Receives why the copies can't be deleted. */
	public function clearCopies(cleared:Void->Void, failed:String->Void):Void
		fileSystem.deleteFiles(cleared, failed);

	/** Decides as `RevalidateCache` does, or as `TrustCache` does when trusted: a copy used while fresh (or always, trusted), queried
		about otherwise, and downloaded when there isn't one. */
	function decide(server:ServerSource, path:String, request:AssetRequest, trusted:Bool, decided:CacheDecision->Void):Void
		readRecord(server, path, request,
			(record,
					there) -> decided(if (record == null) Download(null, null,
					there) else if (trusted
					|| Date.now().getTime() / 1000 < record.freshUntil) UseCopy(record) else Download(record, null, true)));

	/** Reads a copy's record: null when there isn't one, or one that doesn't read as a record (an older shape, or a file edited by
		hand); there indicates whether a file was at its path. */
	function readRecord(server:ServerSource, path:String, request:AssetRequest, read:(record:Null<CopyRecord>, there:Bool) -> Void):Void {
		request.cancel = fileSystem.read(recordPath(server, path), 1 << 16, bytes -> {
			if (request.aborted)
				return;
			var value:Dynamic = try Json.parse(bytes.toString()) catch (_:Dynamic) null;
			var valid = value != null
				&& Std.isOfType(value.size, Int)
				&& value.size >= 0
				&& Std.isOfType(value.freshUntil, Float)
				&& (value.label == null || Std.isOfType(value.label, String))
				&& (value.etag == null || Std.isOfType(value.etag, String))
				&& (value.lastModified == null || Std.isOfType(value.lastModified, String));
			read(valid ? value : null, true);
		}, () -> if (!request.aborted) read(null, false),
			_ -> if (!request.aborted) read(null, true));
	}

	function readCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, loaded:Bytes->Void, gone:Void->Void):Void {
		function lost()
			forget(server, path, () -> if (!request.aborted) gone(), _ -> if (!request.aborted) gone());
		request.cancel = fileSystem.read(filePath(server, path), AssetSource.MAX_BYTES, bytes -> if (!request.aborted) {
			if (bytes.length == record.size)
				loaded(bytes);
			else
				lost();
		}, () -> if (!request.aborted) lost(), _ -> if (!request.aborted) lost());
	}

	function locateCopy(server:ServerSource, path:String, request:AssetRequest, record:CopyRecord, located:(String, Void->Void) -> Void, gone:Void->Void,
			failed:String->Void):Void {
		function lost()
			forget(server, path, () -> if (!request.aborted) gone(), _ -> if (!request.aborted) gone());
		var file = filePath(server, path);
		fileSystem.getInfo(file, (size, _) -> {
			if (request.aborted)
				return;
			if (size != record.size) {
				lost();
				return;
			}
			fileSystem.locate(file, (location, release) -> {
				if (request.aborted)
					release();
				else
					located(location, release);
			}, () -> if (!request.aborted) lost(),
				message -> if (!request.aborted) failed(message));
		}, () -> if (!request.aborted) lost(),
			message -> if (!request.aborted) failed(message));
	}

	function store(server:ServerSource, path:String, bytes:Bytes, record:CopyRecord, replacing:Bool, stored:Void->Void, failed:String->Void):Void {
		// With each copy, so the URL is there again after the file system is emptied, by these copies or by others over it.
		if (!naming.exists(server.directory)) {
			naming.set(server.directory, true);
			fileSystem.write('${server.directory}/url', Bytes.ofString(server.base), () -> naming.remove(server.directory), message -> {
				naming.remove(server.directory);
				Log.warn('${server.base}\'s URL can\'t be stored: $message', "assets");
			});
		}
		function write()
			fileSystem.write(filePath(server, path), bytes, () -> {
				writeRecord(server, path, record);
				stored();
			}, failed);
		if (replacing)
			fileSystem.deleteFile(recordPath(server, path), write, failed);
		else
			write();
	}

	function writeRecord(server:ServerSource, path:String, record:CopyRecord):Void
		fileSystem.write(recordPath(server, path), Bytes.ofString(Json.stringify(record)), () -> {},
			message -> Log.warn('$path\'s record can\'t be stored: $message', "assets"));

	function forget(server:ServerSource, path:String, forgotten:Void->Void, failed:String->Void):Void
		fileSystem.deleteFile(recordPath(server, path), () -> fileSystem.deleteFile(filePath(server, path), forgotten, failed), failed);

	/** Deletes every copy under a directory of the server's files, and their records, records first. */
	function forgetUnder(server:ServerSource, directory:String, forgotten:Void->Void):Void
		deleteUnder('${server.directory}/records/$directory', () -> deleteUnder('${server.directory}/files/$directory', forgotten));

	// Every file under a directory deleted, its subdirectories' too.
	function deleteUnder(directory:String, deleted:Void->Void):Void
		fileSystem.list(directory, names -> {
			var left = names.length + 1;
			function one()
				if (--left == 0)
					deleted();
			for (name in names)
				if (StringTools.endsWith(name, "/"))
					deleteUnder(directory + "/" + name.substr(0, name.length - 1), one);
				else
					fileSystem.deleteFile(directory + "/" + name, one, _ -> one());
			one();
		}, deleted, _ -> deleted());

	function listServerCopies(server:ServerSource, directory:String, listed:Array<String>->Void, failed:String->Void):Void
		listUnder('${server.directory}/files', directory, listed, failed);

	// The paths of the files under a directory of a root, its subdirectories' too, from the root; an empty list when the directory isn't
	// there.
	function listUnder(root:String, directory:String, listed:Array<String>->Void, failed:String->Void):Void {
		var paths = [], left = 1, failure:Null<String> = null;
		function one()
			if (--left == 0)
				failure == null ? listed(paths) : failed(failure);
		function walk(under:String)
			fileSystem.list(root + (under == "" ? "" : '/$under'), names -> {
				for (name in names) {
					var path = under == "" ? name : '$under/$name';
					if (StringTools.endsWith(name, "/")) {
						left++;
						walk(path.substr(0, path.length - 1));
					} else
						paths.push(path);
				}
				one();
			}, one, message -> {
				if (failure == null)
					failure = message;
				one();
			});
		walk(directory);
	}

	static function recordPath(server:ServerSource, path:String):String
		return '${server.directory}/records/$path';

	static function filePath(server:ServerSource, path:String):String
		return '${server.directory}/files/$path';
}
