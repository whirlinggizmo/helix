import haxe.io.Bytes;
import helix.platform.IClipboard;
import helix.raylib.*;
import helix.raylib.Raylib.*;
import helix.raylib.internal.Runtime;
import helix.services.input.Mouse;
import helix.services.input.Touch;
import helix.services.window.Window;

/** Checks helix-raylib's Async requests, raylib's window and cursor requests, and writes over fakes (services' `FakeWindow`, `FakeEvents`, `FakeDevices` and
	`FakeFileSystem`, and a clipboard here): each reports once, at a later poll and never during its call, `done` once the platform
	reflects it and `failed` with the reason where it refuses; a request the platform can't issue is refused with why; a write is done
	once the saves are written, or the application's save callback has reported it wrote, and fails when they can't be. */
@:access(helix.raylib.internal.Runtime)
class AsyncTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static var window:FakeWindow;
	static var devices:FakeDevices;
	static var clipboard:FakeClipboard;

	// A frame's polls, as Runtime's: the services, the work left for later, then the events, which the window's results arrive after.
	static function frame():Void {
		Runtime.pollAll();
		var now = Runtime.waiting;
		Runtime.waiting = [];
		for (f in now)
			f();
		Runtime.events.poll();
		window.answer();
		devices.answer();
		clipboard.answer();
	}

	static function pump(answered:Void->Bool):Void {
		for (_ in 0...1000) {
			if (answered())
				return;
			frame();
		}
		throw "never completed";
	}

	// Calls a request, checking it reports once, after its call: "done", or "failed: " and the reason.
	static function answer(request:(done:Void->Void, failed:String->Void)->Void):String {
		var answers:Array<String> = [], calling = true;
		request(() -> answers.push(calling ? "during the call" : "done"), error -> answers.push(calling ? "during the call" : 'failed: $error'));
		calling = false;
		pump(() -> answers.length > 0);
		for (_ in 0...3)
			frame();
		check(answers.length == 1, 'reported once: $answers');
		return answers[0];
	}

	static function main():Void {
		SetTraceLogLevel(LOG_NONE);
		window = new FakeWindow();
		Runtime.window = window;
		Runtime.events = new FakeEvents();
		Runtime.screen = new Window(window, Runtime.events);
		devices = new FakeDevices();
		Runtime.mouseAdapter = devices;
		Runtime.mouseService = new Mouse(Runtime.events, devices);
		clipboard = new FakeClipboard();
		Runtime.clipboardAdapter = clipboard;
		var files = new FakeFileSystem();
		Runtime.polled.push(files);
		Runtime.setFiles(files, []);

		// The window's requests.
		check(answer((d, f) -> SetWindowSizeAsync(640, 360, d, f)) == "done"
			&& GetScreenWidth() == 640, "SetWindowSizeAsync: done once resized");
		check(answer((d, f) -> SetWindowSizeAsync(0, 360, d, f)) == "failed: 0 x 360 is under 1 pixel", "a size the window can't request is refused");
		window.refusing.push("size");
		check(answer((d, f) -> SetWindowSizeAsync(800, 600, d, f)) == "failed: size refused" && GetScreenWidth() == 640,
			"the platform's refusal, with its reason");
		check(answer((d, f) -> SetWindowPositionAsync(10, 20, d, f)) == "done" && GetWindowPosition().x == 10, "SetWindowPositionAsync");
		check(answer((d, f) -> MaximizeWindowAsync(d, f)) == "done" && IsWindowMaximized(), "MaximizeWindowAsync");
		check(answer((d, f) -> RestoreWindowAsync(d, f)) == "done" && !IsWindowMaximized(), "RestoreWindowAsync from maximized");
		check(answer((d, f) -> MinimizeWindowAsync(d, f)) == "done" && IsWindowMinimized(), "MinimizeWindowAsync");
		check(answer((d, f) -> RestoreWindowAsync(d, f)) == "done" && !IsWindowMinimized(), "RestoreWindowAsync from minimized");
		check(answer((d, f) -> SetWindowMonitorAsync(1, d, f)) == "done" && GetCurrentMonitor() == 1, "SetWindowMonitorAsync");
		check(answer((d, f) -> SetWindowMonitorAsync(5, d, f)) == "failed: there isn't a monitor 5", "a monitor that isn't there");
		check(answer((d, f) -> SetWindowOpacityAsync(.5, d, f)) == "done" && window.opacity == .5, "SetWindowOpacityAsync");
		check(answer((d, f) -> SetWindowMinSizeAsync(100, 80, d, f)) == "done"
			&& answer((d, f) -> SetWindowMaxSizeAsync(1000, 800, d, f)) == "done"
			&& window.limits.join(",") == "minimum 100 80,maximum 1000 800",
			"SetWindowMinSizeAsync and SetWindowMaxSizeAsync");
		check(answer((d, f) -> SetWindowFocusedAsync(d, f)) == "done", "SetWindowFocusedAsync");
		window.refusing.push("focus");
		check(answer((d, f) -> SetWindowFocusedAsync(d, f)) == "failed: focus refused", "SetWindowFocusedAsync refused");
		check(answer((d, f) -> ToggleFullscreenAsync(d, f)) == "done"
			&& IsWindowFullscreen()
			&& IsWindowState(FLAG_FULLSCREEN_MODE)
			&& !IsWindowState(FLAG_BORDERLESS_WINDOWED_MODE),
			"ToggleFullscreenAsync");
		// Borderless is distinguished from fullscreen, as raylib's: from fullscreen it switches, and again reverts to the window.
		check(answer((d, f) -> ToggleBorderlessWindowedAsync(d, f)) == "done"
			&& !IsWindowFullscreen()
			&& IsWindowState(FLAG_BORDERLESS_WINDOWED_MODE)
			&& window.fullscreen,
			"ToggleBorderlessWindowedAsync from fullscreen");
		check(answer((d, f) -> ToggleBorderlessWindowedAsync(d, f)) == "done"
			&& !IsWindowFullscreen()
			&& !IsWindowState(FLAG_BORDERLESS_WINDOWED_MODE)
			&& !window.fullscreen,
			"ToggleBorderlessWindowedAsync, back");
		check(answer((d, f) -> ToggleBorderlessWindowedAsync(d, f)) == "done"
			&& answer((d, f) -> ToggleFullscreenAsync(d, f)) == "done"
			&& IsWindowFullscreen()
			&& !IsWindowState(FLAG_BORDERLESS_WINDOWED_MODE),
			"ToggleFullscreenAsync from borderless");
		check(answer((d, f) -> ToggleFullscreenAsync(d, f)) == "done" && !window.fullscreen, "ToggleFullscreenAsync, back");
		// raylib's ToggleFullscreen returns at once, and IsWindowFullscreen follows the window, refused or not.
		ToggleFullscreen();
		for (_ in 0...3)
			frame();
		check(IsWindowFullscreen() && window.fullscreen, "ToggleFullscreen");
		ToggleFullscreen();
		for (_ in 0...3)
			frame();
		check(!IsWindowFullscreen() && !window.fullscreen, "ToggleFullscreen, back");
		window.refusing.push("fullscreen");
		ToggleFullscreen();
		for (_ in 0...3)
			frame();
		check(!IsWindowFullscreen() && !window.fullscreen, "ToggleFullscreen refused");
		window.refusing.remove("fullscreen");
		// raylib's window requests return at once, the window's reads following the window.
		window.refusing.remove("size");
		SetWindowSize(640, 480);
		MaximizeWindow();
		for (_ in 0...3)
			frame();
		check(window.width == 640 && window.height == 480 && IsWindowMaximized(), "SetWindowSize and MaximizeWindow");
		RestoreWindow();
		MinimizeWindow();
		for (_ in 0...3)
			frame();
		check(IsWindowMinimized(), "MinimizeWindow");
		RestoreWindow();
		ToggleBorderlessWindowed();
		for (_ in 0...3)
			frame();
		check(!IsWindowMinimized()
			&& IsWindowState(FLAG_BORDERLESS_WINDOWED_MODE)
			&& !IsWindowFullscreen(), "RestoreWindow and ToggleBorderlessWindowed");
		ToggleBorderlessWindowed();
		SetWindowPosition(10, 20);
		SetWindowMonitor(1);
		SetWindowOpacity(.25);
		SetWindowMinSize(50, 40);
		SetWindowMaxSize(900, 700);
		SetWindowFocused();
		for (_ in 0...3)
			frame();
		check(!window.fullscreen
			&& GetCurrentMonitor() == 1
			&& window.opacity == .25
			&& window.limits.join(",").indexOf("minimum 50 40") >= 0,
			"SetWindowPosition, SetWindowMonitor, SetWindowOpacity, SetWindowMinSize, SetWindowMaxSize and SetWindowFocused");
		DisableCursor();
		var hidden = IsCursorHidden();
		for (_ in 0...3)
			frame();
		check(hidden && devices.locked, "DisableCursor: hidden from the call, locked after");
		EnableCursor();
		for (_ in 0...3)
			frame();
		check(!IsCursorHidden() && !devices.locked, "EnableCursor");

		// The cursor's lock and the clipboard, which the fakes respond to at the next poll, as the platform's do.
		check(answer((d, f) -> DisableCursorAsync(d, f)) == "done"
			&& devices.locked
			&& IsCursorHidden(), "DisableCursorAsync: done after the call");
		check(answer((d, f) -> EnableCursorAsync(d, f)) == "done" && !devices.locked && !IsCursorHidden(), "EnableCursorAsync");
		check(answer((d, f) -> SetClipboardTextAsync("copied", d, f)) == "done" && clipboard.text == "copied", "SetClipboardTextAsync");
		clipboard.refusing = true;
		check(answer((d, f) -> SetClipboardTextAsync("again", d, f)) == "failed: a keyboard isn't connected", "SetClipboardTextAsync refused");
		check(answer((d, f) -> GetClipboardTextAsync(text -> text == "copied" ? d() : f(text), f)) == "done", "GetClipboardTextAsync");

		// The writes, stored in the saves.
		check(answer((d, f) -> SaveFileTextAsync("notes.txt", "hello", d, f)) == "done"
			&& files.writes == 1, "SaveFileTextAsync: done once written");
		var read:Null<String> = null;
		LoadFileTextAsync("notes.txt", text -> read = text, e -> throw e);
		pump(() -> read != null);
		check(read == "hello", "and read back");
		check(answer((d, f) -> SaveFileDataAsync("bytes.bin", Bytes.ofString("abc"), 3, d, f)) == "done", "SaveFileDataAsync");
		var bytes:Null<Bytes> = null;
		LoadFileDataAsync("bytes.bin", b -> bytes = b, e -> throw e);
		pump(() -> bytes != null);
		check(bytes.toString() == "abc", "and read back");

		// The saved files alone, read without a request for the application's files: those are counted as they are read.
		var shipped = new CountingFileSystem();
		shipped.files.set("levels/1.txt", Bytes.ofString("level one"));
		Runtime.polled.push(shipped);
		Runtime.setFiles(files, [new helix.services.assets.FileSystemSource(shipped)]);
		function savedText(fileName:String):String
			return answer((d, f) -> LoadSavedFileTextAsync(fileName, text -> {
				read = text;
				d();
			}, f));
		function savedData(fileName:String):String
			return answer((d, f) -> LoadSavedFileDataAsync(fileName, b -> {
				bytes = b;
				d();
			}, f));
		check(savedText("notes.txt") == "done" && read == "hello", "LoadSavedFileTextAsync reads what SaveFileTextAsync wrote");
		check(savedData("bytes.bin") == "done" && bytes.toString() == "abc", "LoadSavedFileDataAsync reads what SaveFileDataAsync wrote");
		check(savedText("bytes.bin") == "done" && read == "abc" && savedData("notes.txt") == "done" && bytes.toString() == "hello",
			"each reads what the other kind of save wrote, as one file");
		check(savedText("best.txt") == "failed: best.txt: a file with that name wasn't saved"
			&& savedData("best.bin") == "failed: best.bin: a file with that name wasn't saved"
			&& shipped.reads == 0,
			"a file never saved fails, without a read of the application's files");
		check(savedText("levels/1.txt") == "failed: levels/1.txt: a file with that name wasn't saved" && shipped.reads == 0,
			"one of the application's files isn't a saved file");
		read = null;
		LoadFileTextAsync("levels/1.txt", text -> read = text, e -> throw e);
		pump(() -> read != null);
		check(read == "level one" && shipped.reads == 1, "LoadFileTextAsync reads it from the application's files");
		function saved(fileName:String):String
			return answer((d, f) -> SavedFileExistsAsync(fileName, yes -> yes ? d() : f("no")));
		var readsBefore = shipped.reads;
		check(saved("notes.txt") == "done" && saved("bytes.bin") == "done", "SavedFileExistsAsync: true for a saved file");
		check(saved("best.txt") == "failed: no" && saved("levels/2.txt") == "failed: no" && shipped.reads == readsBefore,
			"SavedFileExistsAsync: false for a file never saved, or one of the application's, without a read of the application's files");

		// FileExistsAsync's log: the request at LOG_DEBUG, a false result's reason at LOG_INFO, and without a load's line.
		shipped.files.set("levels/3.txt", Bytes.ofString("level three"));
		var lines:Array<String> = [];
		SetTraceLogLevel(LOG_DEBUG);
		SetTraceLogCallback((level, text) -> if (text.indexOf("levels/3.txt") >= 0 || text.indexOf("gone.txt") >= 0) lines.push('$level $text'));
		function exists(fileName:String):String
			return answer((d, f) -> FileExistsAsync(fileName, yes -> yes ? d() : f("no")));
		check(exists("levels/3.txt") == "done" && lines.join(",") == '$LOG_DEBUG FILEIO: [levels/3.txt] Checking whether the file exists',
			'FileExistsAsync: true for one of the application\'s files, the request alone logged: $lines');
		lines.resize(0);
		check(exists("gone.txt") == "failed: no"
			&& lines.join(",") == '$LOG_DEBUG FILEIO: [gone.txt] Checking whether the file exists,$LOG_INFO FILEIO: [gone.txt] File not found in any of the asset sources',
			'FileExistsAsync: false for a file that isn\'t in any source, the reason logged as information: $lines');
		SetTraceLogCallback(null);
		SetTraceLogLevel(LOG_NONE);

		// Listings: the files the application wrote and its own files, in their directories.
		check(answer((d, f) -> SaveFileTextAsync("saves/a.txt", "a", d, f)) == "done"
			&& answer((d, f) -> SaveFileDataAsync("saves/b.dat", Bytes.ofString("b"), 1, d, f)) == "done"
			&& answer((d, f) -> SaveFileTextAsync("saves/deep/c.txt", "c", d, f)) == "done",
			"writes into directories");
		function list(dirPath:String):String {
			var listed:Null<FilePathList> = null;
			LoadDirectoryFilesAsync(dirPath, l -> listed = l);
			pump(() -> listed != null);
			return listed.paths.join(",");
		}
		check(list("") == "bytes.bin,levels,notes.txt,saves", 'the root lists what was written there and the application\'s files: ${list("")}');
		check(list("saves") == "saves/a.txt,saves/b.dat,saves/deep", 'a directory: ${list("saves")}');
		check(list("levels") == "levels/1.txt,levels/3.txt", 'a directory of the application\'s files: ${list("levels")}');
		check(list("nowhere") == "", "a directory not found anywhere doesn't list anything");
		var filtered:Null<FilePathList> = null;
		LoadDirectoryFilesExAsync("saves", ".txt", true, l -> filtered = l);
		pump(() -> filtered != null);
		check(filtered.paths.join(",") == "saves/a.txt,saves/deep/c.txt", 'by extension, with the subdirectories: ${filtered.paths}');
		var exists:Array<Bool> = [];
		for (dir in ["saves/deep", "nowhere", "."])
			DirectoryExistsAsync(dir, yes -> exists.push(yes));
		pump(() -> exists.length == 3);
		check(exists.join(",") == "true,false,true", 'directories exist when a file is in them, and the root always: $exists');

		check(answer((d,
				f) -> LoadFileDataAsync("/elsewhere/a.txt", _ -> d(), f)) == "failed: Invalid file path: /elsewhere/a.txt is outside every asset host ("
			+ [
				for (host in helix.raylib.internal.Runtime.assetHosts())
					helix.raylib.internal.Runtime.hostRoot(host)
			].join(", ")
				+ ")",
			"an absolute path outside the roots: refused, named as the application named it");
		check(answer((d, f) -> LoadFileDataAsync("saves/../saves/a.txt", bytes -> bytes.toString() == "a" ? d() : f(bytes.toString()), f)) == "done",
			"a saved file read through . and ..");
		check(answer((d, f) -> SaveFileDataAsync("none.bin", Bytes.ofString("abc"), 9, d, f)) == "failed: none.bin: there aren't 9 bytes to write",
			"more bytes than there are");
		files.failWrites = true;
		check(StringTools.startsWith(answer((d, f) -> SaveFileTextAsync("notes.txt", "lost", d, f)), "failed: notes.txt: "), "a write that fails");
		files.failWrites = false;
		var image = GenImageColor(2, 2, RED);
		check(answer((d, f) -> ExportImageAsync(image, "red.png", d, f)) == "done", "ExportImageAsync");
		check(answer((d, f) -> ExportImageAsync(image, "red.bmp", d, f)) == "failed: red.bmp: Failed to export image", "an image of another kind");
		check(answer((d, f) -> ExportImageAsCodeAsync(image, "red.h", d, f)) == "done", "ExportImageAsCodeAsync");
		check(answer((d, f) -> ExportDataAsCodeAsync(Bytes.ofString("abc"), 3, "abc.h", d, f)) == "done", "ExportDataAsCodeAsync");
		check(answer((d, f) -> ExportMeshAsync(GenMeshCube(1, 1, 1), "cube.ply", d, f)) == "failed: cube.ply: only .obj files are written",
			"ExportMeshAsync of another kind");

		// Through the application's callback, which writes during the call and reports the result by what it returned.
		var written = "";
		SetSaveFileTextCallback((fileName, text) -> {
			written = fileName;
			return fileName != "refused.obj";
		});
		check(answer((d, f) -> ExportMeshAsync(GenMeshCube(1, 1, 1), "cube.obj", d, f)) == "done"
			&& written == "cube.obj", "ExportMeshAsync");
		check(answer((d,
				f) -> ExportMeshAsync(GenMeshCube(1, 1, 1), "refused.obj", d, f)) == "failed: refused.obj: the application's save callback didn't write it",
			"what the application's callback refused");
		check(answer((d, f) -> ExportMeshAsCodeAsync(GenMeshCube(1, 1, 1), "cube.h", d, f)) == "done", "ExportMeshAsCodeAsync");
		check(answer((d, f) -> ExportFontAsCodeAsync(GetFontDefault(), "font.h", d, f)) == "done", "ExportFontAsCodeAsync");
		var list = LoadAutomationEventList(null);
		check(answer((d, f) -> ExportAutomationEventListAsync(list, "list.txt", d, f)) == "done", "ExportAutomationEventListAsync");
		var wave = new Wave(4, 8000, 16, 1, Bytes.alloc(8));
		check(answer((d, f) -> ExportWaveAsCodeAsync(wave, "wave.h", d, f)) == "done", "ExportWaveAsCodeAsync");
		SetSaveFileDataCallback((fileName, data, size) -> true);
		check(answer((d, f) -> ExportWaveAsync(wave, "wave.wav", d, f)) == "done", "ExportWaveAsync");
		check(answer((d, f) -> ExportWaveAsync(wave, "wave.qoa", d, f)) == "failed: wave.qoa: Failed to export wave data", "a wave of another kind");

		// The first finger is where the mouse is while every finger is up, as raylib's.
		Runtime.touchService = new Touch(Runtime.events, devices);
		(cast Runtime.events : FakeEvents).next.push(MouseMove(30, 40));
		Runtime.events.poll();
		Runtime.mouseService.poll();
		Runtime.touchService.poll();
		check(GetTouchPointCount() == 0 && GetTouchX() == 30 && GetTouchY() == 40 && GetTouchPosition(1).x == 0, "GetTouchPosition(0) follows the mouse");

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}

/** A clipboard responding at the next `answer`, as an `IEvents.poll` would: its text stored, or refused while `refusing`. */
class FakeClipboard implements IClipboard {
	/** Gets the text last placed on it. */
	public var text(default, null) = "";

	/** Gets or sets whether writes are refused. */
	public var refusing = false;

	// The responses due at the next answer().
	var due:Array<Void->Void> = [];

	/** Creates an empty one. */
	public function new() {}

	/** Responds to the calls issued since the last one, as an `IEvents.poll` would. */
	public function answer():Void {
		var now = due;
		due = [];
		for (f in now)
			f();
	}

	public function requestText(read:String->Void, ?failed:String->Void):Bool {
		var kept = text;
		due.push(() -> read(kept));
		return true;
	}

	public function setText(text:String, ?done:Void->Void, ?failed:String->Void):Void {
		if (refusing) {
			due.push(() -> if (failed != null) failed("a keyboard isn't connected"));
			return;
		}
		this.text = text;
		due.push(() -> if (done != null) done());
	}

	public function requestImage(read:Bytes->Void, ?failed:String->Void):Bool {
		due.push(() -> if (failed != null) failed("the clipboard doesn't contain an image"));
		return true;
	}

	public function setImage(png:Bytes, ?done:Void->Void, ?failed:String->Void):Void {
		due.push(() -> if (failed != null) failed("the clipboard doesn't accept images"));
	}

	public function dispose():Void {}
}

/** Counts the reads of a file system in memory. */
class CountingFileSystem extends FakeFileSystem {
	/** Gets how many files were requested. */
	public var reads(default, null) = 0;

	override public function read(path:String, maxBytes:Int, loaded:Bytes->Void, missing:Void->Void, failed:String->Void):Void->Void {
		reads++;
		return super.read(path, maxBytes, loaded, missing, failed);
	}
}
