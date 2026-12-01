package helix.raylib.internal;

import haxe.io.Bytes;
import helix.platform.IFileSystem;

/** Contains the files raylib's `SetLoadFileDataCallback` supplies, as a file system read first, before the application's own files: what
	the callback returns is the file, and a file it doesn't return (null) is missing here, so the next source is read. It completes at
	the next poll, as every file system does, and can't be written. */
@:noCompletion
class CallbackFiles implements IFileSystem {
	/** The application's callback, or null when there isn't one. */
	public static var load:Null<String->Null<Bytes>> = null;

	final waiting:Array<Void->Void> = [];

	/** Creates the file system. */
	public function new() {}

	public var root(get, never):String;

	function get_root():String
		return "raylib's load callback";

	public var canWrite(get, never):Bool;

	function get_canWrite():Bool
		return false;

	public function read(path:String, maxBytes:Int, loaded:Bytes->Void, missing:Void->Void, failed:String->Void):Void->Void {
		var aborted = false;
		waiting.push(() -> {
			if (aborted)
				return;
			var bytes = load == null ? null : load(path);
			if (bytes == null)
				missing();
			else if (bytes.length > maxBytes)
				failed('$path: larger than $maxBytes bytes');
			else
				loaded(bytes);
		});
		return () -> aborted = true;
	}

	public function write(path:String, bytes:Bytes, written:Void->Void, failed:String->Void):Void
		waiting.push(() -> failed('$path: raylib\'s load callback can\'t be written'));

	public function deleteFile(path:String, deleted:Void->Void, failed:String->Void):Void
		waiting.push(() -> failed('$path: raylib\'s load callback can\'t be written'));

	public function deleteFiles(deleted:Void->Void, failed:String->Void):Void
		waiting.push(() -> failed('raylib\'s load callback can\'t be written'));

	public function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:Void->Void, failed:String->Void):Void
		waiting.push(() -> {
			var bytes = load == null ? null : load(path);
			bytes == null ? missing() : found(bytes.length, 0);
		});

	// The callback returns files by name; it doesn't have directories.
	public function list(directory:String, listed:Array<String>->Void, missing:Void->Void, failed:String->Void):Void
		waiting.push(missing);

	// Its files are in memory, not where a stream could read them, so each is missing here and a stream reads the application's own.
	public function locate(path:String, located:(location:String, release:Void->Void) -> Void, missing:Void->Void, failed:String->Void):Void
		waiting.push(missing);

	public function poll():Void {
		var now = waiting.copy();
		waiting.resize(0);
		for (f in now)
			f();
	}

	public function dispose():Void
		waiting.resize(0);
}
