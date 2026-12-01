package helix.platform.adapters.filesystem.native;

import haxe.io.Bytes;
import haxe.io.Path;
import helix.platform.IFileSystem;
import helix.platform.adapters.shared.AtomicFile;
import helix.platform.FilePath;
import helix.platform.adapters.shared.Mailbox;
import sys.thread.Thread;

/** Provides `IFileSystem` natively: files under a directory on disk, each operation on a worker thread.

	A write is whole or not at all (`AtomicFile`), so a reader never observes half a file. A located file is its path, and doesn't
	require a release. A file's information is its stat: its size, and its modification time to the second or finer, as the OS stores
	it. */
class NativeFileSystemAdapter implements IFileSystem {
	var directory:String;
	var writable:Bool;
	var mailbox = new Mailbox();

	/** Creates a file system over a directory, created when first written.

		@param options  The directory, and whether it is read-only. */
	public function new(options:NativeFileSystemAdapterOptions) {
		directory = options.directory;
		writable = !options.readOnly;
	}

	public var root(get, never):String;

	function get_root():String
		return directory;

	public var canWrite(get, never):Bool;

	function get_canWrite():Bool
		return writable;

	// Executes work on a worker thread; what it returns is called on the main thread at a later poll, unless aborted.
	function run(work:Void->(Void->Void)):Void->Void {
		var aborted = false;
		Thread.create(() -> {
			var answer = work();
			mailbox.post(() -> if (!aborted) answer());
		});
		return () -> aborted = true;
	}

	static inline var READ_ONLY = "Read-only file system";

	// A refusal, reported at a later poll.
	function refuse(failed:String->Void, message:String):Void->Void {
		var aborted = false;
		mailbox.post(() -> if (!aborted) failed(message));
		return () -> aborted = true;
	}

	public function read(path:String, maxBytes:Int, loaded:Bytes->Void, missing:Void->Void, failed:String->Void):Void->Void {
		if (!FilePath.isValid(path))
			return refuse(failed, FilePath.whyInvalid(path));
		var file = Path.join([directory, path]);
		return run(() -> try {
			if (!sys.FileSystem.exists(file))
				missing;
			else if (sys.FileSystem.stat(file).size > maxBytes)
				() -> failed("File exceeds byte limit");
			else {
				var bytes = sys.io.File.getBytes(file);
				() -> loaded(bytes);
			}
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function write(path:String, bytes:Bytes, written:Void->Void, failed:String->Void):Void {
		if (!writable || !FilePath.isValid(path)) {
			refuse(failed, writable ? FilePath.whyInvalid(path) : READ_ONLY);
			return;
		}
		var file = Path.join([directory, path]);
		run(() -> try {
			AtomicFile.write(file, bytes);
			written;
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function deleteFile(path:String, deleted:Void->Void, failed:String->Void):Void {
		if (!writable || !FilePath.isValid(path)) {
			refuse(failed, writable ? FilePath.whyInvalid(path) : READ_ONLY);
			return;
		}
		var file = Path.join([directory, path]);
		run(() -> try {
			if (sys.FileSystem.exists(file))
				sys.FileSystem.deleteFile(file);
			deleted;
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function deleteFiles(deleted:Void->Void, failed:String->Void):Void {
		if (!writable) {
			refuse(failed, READ_ONLY);
			return;
		}
		run(() -> try {
			if (sys.FileSystem.exists(directory))
				removeContents(directory);
			deleted;
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	// Deletes what dir contains; dir itself remains. A link is deleted as an entry and never traversed, as `rm -r` does. Each entry is
	// deleted as a file first, which deletes a file and a link, but for a Windows link to a directory. Then it is deleted as a directory,
	// which deletes that link and an empty directory. Only a directory of dir's own that refuses both is emptied first.
	static function removeContents(dir:String):Void
		for (entry in sys.FileSystem.readDirectory(dir)) {
			var path = Path.join([dir, entry]);
			if (deletes(() -> sys.FileSystem.deleteFile(path)) || deletes(() -> sys.FileSystem.deleteDirectory(path)))
				continue;
			if (!isOwnDirectory(dir, entry))
				// Refused again, with the reason.
				sys.FileSystem.deleteFile(path);
			removeContents(path);
			sys.FileSystem.deleteDirectory(path);
		}

	// Whether a deletion deleted.
	static function deletes(delete:Void->Void):Bool
		return try {
			delete();
			true;
		} catch (_:Dynamic)
			false;

	// Whether an entry is a directory and not a link to one: a link's real path is its target's. Windows' full path doesn't follow a link,
	// so there a link the OS refused to delete counts as a directory.
	static function isOwnDirectory(dir:String, entry:String):Bool {
		var path = Path.join([dir, entry]);
		return sys.FileSystem.isDirectory(path)
			&& (Sys.systemName() == "Windows" || sys.FileSystem.fullPath(path) == Path.join([sys.FileSystem.fullPath(dir), entry]));
	}

	public function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:Void->Void, failed:String->Void):Void {
		if (!FilePath.isValid(path)) {
			refuse(failed, FilePath.whyInvalid(path));
			return;
		}
		var file = Path.join([directory, path]);
		run(() -> try {
			if (!sys.FileSystem.exists(file) || sys.FileSystem.isDirectory(file))
				missing;
			else {
				var stat = sys.FileSystem.stat(file);
				var size = stat.size, modified = stat.mtime.getTime() / 1000;
				() -> found(size, modified);
			}
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function list(path:String, listed:Array<String>->Void, missing:Void->Void, failed:String->Void):Void {
		if (path != "" && !FilePath.isValid(path)) {
			refuse(failed, FilePath.whyInvalid(path));
			return;
		}
		var dir = path == "" ? directory : Path.join([directory, path]);
		run(() -> try {
			if (!sys.FileSystem.exists(dir))
				path == "" ? () -> listed([]) : missing;
			else if (!sys.FileSystem.isDirectory(dir))
				missing;
			else {
				var names = [
					for (entry in sys.FileSystem.readDirectory(dir))
						sys.FileSystem.isDirectory(Path.join([dir, entry])) ? entry + "/" : entry
				];
				names.sort(Reflect.compare);
				() -> listed(names);
			}
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function locate(path:String, located:(location:String, release:Void->Void) -> Void, missing:Void->Void, failed:String->Void):Void {
		if (!FilePath.isValid(path)) {
			refuse(failed, FilePath.whyInvalid(path));
			return;
		}
		var file = Path.join([directory, path]);
		run(() -> try {
			sys.FileSystem.exists(file) ? () -> located(file, () -> {}) : missing;
		} catch (error:Dynamic) {
			var message = Std.string(error);
			() -> failed(message);
		});
	}

	public function poll():Void
		mailbox.deliver();

	/** Doesn't do anything to close: a worker still running finishes on its own, and its result is discarded. */
	public function dispose():Void {}
}
