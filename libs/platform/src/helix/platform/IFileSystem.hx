package helix.platform;

import haxe.io.Bytes;

/** Defines files on this machine under one root, read and written whole by path.

	Natively the root is a directory on disk. In a page it is an IndexedDB database. A file on a server is read through `IHttp` instead.

	A file is reached by its path. It is read whole or located for streaming, and written whole or not at all, without seeking. Its size
	and when it was last written are retrieved with `getInfo`, and a directory's files and subdirectories with `list`. A directory is
	created by writing a file under it, as a page doesn't have directories of its own; the interface doesn't have a call that creates or
	deletes one. These are a page's limits, maintained natively so an application works the same on both.

	A path is plain names joined by `/`, such as `audio/music.ogg`. Names use letters, digits, `_`, `-` and `.`, and the path is at most
	256 characters. An absolute path, an empty name, `.` or `..` is refused through `failed`, with the reason `FilePath.whyInvalid` returns.

	One of each call's callbacks is called once, on the main thread, never during the call. `missing` is called when the file isn't there,
	and `failed` receives why for anything else.

	```haxe
	files.read("levels/1.json", 1 << 20, bytes -> start(bytes), () -> trace("no level 1"), why -> trace(why));
	```
 */
interface IFileSystem extends IPollable {
	/** Gets the root as the adapter received it, which is a directory or a database's name. */
	var root(get, never):String;

	/** Gets a value indicating whether files can be written here.

		It is false when the file system was opened read-only, as over the files an application ships with. */
	var canWrite(get, never):Bool;

	/** Reads a whole file.

		@param path  The file's path under the root.
		@param maxBytes  The largest file to read; a larger one fails.
		@param loaded  Receives the file's bytes.
		@param missing  Called when a file doesn't exist at the path.
		@param failed  Receives why it can't be read.
		@return  The abort: the callbacks aren't called after it. */
	function read(path:String, maxBytes:Int, loaded:Bytes->Void, missing:Void->Void, failed:String->Void):Void->Void;

	/** Writes a whole file, replacing what is there.

		A reader never receives half of it. The directories above the file are created.
		@param path  The file's path under the root.
		@param bytes  The file's contents.
		@param written  Called once the file is stored.
		@param failed  Receives why the file can't be written: a root that can't be written (`canWrite`), a lack of room, or the
			platform's reason. */
	function write(path:String, bytes:Bytes, written:Void->Void, failed:String->Void):Void;

	/** Deletes a file.

		Deleting a file that isn't there succeeds.
		@param path  The file's path under the root.
		@param deleted  Called once the file is deleted.
		@param failed  Receives why the file can't be deleted. */
	function deleteFile(path:String, deleted:Void->Void, failed:String->Void):Void;

	/** Deletes every file under the root, as when clearing a cache.

		A link under the root is deleted as an entry, and what it points to is retained, as `rm -r` retains it. A path naming a file
		through a link reads, writes and deletes that file.

		@param deleted  Called once the files are deleted.
		@param failed  Receives why the files can't be deleted. */
	function deleteFiles(deleted:Void->Void, failed:String->Void):Void;

	/** Determines a file's size and when it was last written.

		A directory isn't a file, so its path is missing here. In a page, a file written before the adapter recorded write times was last
		written at 0.
		@param path  The file's path under the root.
		@param found  Receives the file's size, in bytes, and when it was last written, in seconds since the Unix epoch.
		@param missing  Called when a file doesn't exist at the path.
		@param failed  Receives why it can't be located. */
	function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:Void->Void, failed:String->Void):Void;

	/** Lists a directory's files' names, and its subdirectories' names ending in `/`.

		Only the directory's own entries are listed, sorted, not its subdirectories' entries. Natively a name that a path can't name (one
		with a space, for example) is listed too, though a call can't reach it. In a page a directory exists while a file is under it.
		@param directory  The directory's path under the root, or "" for the root.
		@param listed  Receives the names, such as `["1.json", "bonus/"]`; an empty list for an empty directory or a root not yet
			written.
		@param missing  Called when a directory doesn't exist at the path, including when a file is there.
		@param failed  Receives why it can't be listed. */
	function list(directory:String, listed:Array<String>->Void, missing:Void->Void, failed:String->Void):Void;

	/** Locates a file, so it can be played as it is read without loading it whole.

		Natively the location is the file's path. In a page it is a URL the audio output plays, retained until `release` is called.
		@param path  The file's path under the root.
		@param located  Receives the location and a function that releases it. That function is called once, when the location is no
			longer read.
		@param missing  Called when a file doesn't exist at the path.
		@param failed  Receives why it can't be located. */
	function locate(path:String, located:(location:String, release:Void->Void) -> Void, missing:Void->Void, failed:String->Void):Void;

	/** Delivers what finished on the platform's threads since the last poll. The application calls it once a frame. */
	function poll():Void;

	/** Closes the file system. What is still in progress finishes without calling back. */
	function dispose():Void;
}
