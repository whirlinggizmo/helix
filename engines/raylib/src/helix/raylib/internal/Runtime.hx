package helix.raylib.internal;

import haxe.io.Bytes;
import helix.platform.Event;
import helix.platform.IAudio;
import helix.platform.IAudioDecoder;
import helix.platform.IEvents;
import helix.platform.IFileSystem;
import helix.platform.IGraphics;
import helix.platform.IImageDecoder;
import helix.platform.IPollable;
import helix.platform.ISystem;
import helix.platform.IWindow;
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.assets.RevalidateCache;
import helix.services.assets.ServerSource;
import helix.services.input.Gamepads;
import helix.services.input.Gestures;
import helix.services.input.Keyboard;
import helix.services.input.Mouse;
import helix.services.input.Touch;
import helix.services.time.Time;
import helix.services.fonts.FontData;
import helix.services.images.ImageData;

using StringTools;

/** Contains what `Raylib`'s functions share: the platform's adapters and the services over them, each created when first required, the
	files in memory, and the frame.

	raylib returns a load's result at once. A page can't wait for a file, so on every target helix-raylib loads through the `...Async`
	functions, which load files into memory here. What `SaveFileText` and `SaveFileData` write are files in the data directory, read
	before the application's own. */
@:noCompletion
class Runtime {
	public static var system:ISystem;
	public static var window:Null<IWindow> = null;
	public static var events:Null<IEvents> = null;

	/** The platform's events adapter itself, which the device adapters are built over; `events` wraps it (`EarlyEvents`). */
	public static var eventsAdapter:Null<IEvents> = null;

	static var early:Null<EarlyEvents> = null;
	public static var graphics:Null<IGraphics> = null;
	public static var frame:Null<Frame> = null;
	public static var time:Null<Time> = null;
	public static var output:Null<IAudio> = null;
	public static var audioDecoder:Null<IAudioDecoder> = null;
	public static var audio:Null<helix.services.audio.Audio> = null;

	/** The application's files, as the preload located them, for what loads from them later (`Audio`, and the `...Async` loads). */
	public static var assets:Null<Assets> = null;

	/** The data directory, where `SaveFileText` and `SaveFileData` write, read first; created with the assets. */
	public static var data:Null<IFileSystem> = null;

	/** The assets over the data directory alone, for the saved files' own reads (`LoadSavedFileDataAsync`); created with the assets. */
	public static var saved:Null<Assets> = null;

	/** The files `LoadMusicStreamFromMemory` plays and the files dropped, read after the data directory and before the application's own,
		created with the assets. */
	public static var memory:Null<MemoryFiles> = null;

	/** Natively, the asset hosts that are directories, each read-only, in the hosts' order, listed as the hosts are set; empty in a page, whose
		files are on its servers. */
	public static final shipped:Array<IFileSystem> = [];

	/** The paths of the files last dropped, once each was read; empty when there weren't any or after `UnloadDroppedFiles`. */
	public static var dropped:Array<String> = [];

	/** The paths of the files last dropped whose bytes `memory` stores: still read after `UnloadDroppedFiles`, as a dropped file stays
		on raylib's disk, until the next drop's files replace them. */
	public static var held:Array<String> = [];

	/** The models, reading glTF files with what they name, created when first required (`modelling`). */
	public static var models:Null<helix.services.models.Models> = null;

	/** The images, decoding the application's image files and a model's, created when first required (`modelling`). */
	public static var decoding:Null<helix.services.images.Images> = null;

	/** What reads a drop's files into memory: set by `DroppedFiles` when the application names a function that reads a drop
		(`IsFileDropped`, `LoadDroppedFiles`, a dropped directory listed), so an application that never reads one never links what reads
		it. While it is null a drop is ignored. It doesn't have an initial value, so the application's start never resets what
		`DroppedFiles` set. */
	public static var dropping:Null<Int->Void>;

	public static final polled:Array<IPollable> = [];

	/** What executes as the window closes, before it does: natively waiting for the files being written, and in a page disposing the
		input adapters created. */
	public static final closing:Array<Void->Void> = [];

	/** The files in memory, by path, as the loads retrieved them: an image file decoded for the GPU (`pictures`, until its texture is
		created, then released), its pixels once an application requested them (`images`, retained), and every file's bytes (`files`). */
	public static final pictures = new Map<String, helix.platform.IDecodedImage>();

	public static final images = new Map<String, ImageData>();

	public static final files = new Map<String, Bytes>();

	/** The frame: whether the window should close, whether it is out of sight (minimized, or its tab in the background), frames
		remaining of the `quit_after_frame` option. */
	public static var shouldClose = false;

	public static var hidden = false;

	/** The screen, as raylib's screen functions read it: the services' window over the platform's, with the window's resizes and its
		fullscreen, created with the window. */
	public static var screen:Null<helix.services.window.Window> = null;

	/** Whether the screen's fullscreen was requested as a borderless window (`ToggleBorderlessWindowed`), which raylib distinguishes
		from fullscreen: true only while the screen is fullscreen. */
	public static var borderless(get, set):Bool;

	static var borderlessAsked = false;

	static function get_borderless():Bool
		return borderlessAsked && screen.fullscreen;

	static function set_borderless(value:Bool):Bool
		return borderlessAsked = value;

	public static var framesLeft = -1;
	public static var exitKey = 256;
	public static var frames = 0;

	// In a page, when the next frame is due by the time's target (`SetTargetFPS`).
	static var frameDue = 0.;

	#if js
	/** Requests a function to be called at the next frame: the page's `requestAnimationFrame`, or a test's own. */
	static var requestFrame:(Float->Void) -> Void = f -> js.Browser.window.requestAnimationFrame(f);

	/** Counts the calls of `WindowShouldClose` since the last frame began: a loop calling it that doesn't end any frame would hang the
		page. */
	public static var unframed = 0;
	#end

	/** The keys pressed this frame, oldest first, as the keyboard has them, read one at a time by `GetKeyPressed`. */
	public static final keysPressed:Array<Int> = [];

	/** The characters typed this frame, as codepoints, oldest first, as the keyboard has them, read one at a time by `GetCharPressed`. */
	public static final charsPressed:Array<Int> = [];

	static var keyboardService:Null<Keyboard> = null;

	/** What reads the keyboard's keys and characters into `keysPressed` and `charsPressed` each poll: set when `keyboard` creates it,
		null until then, so an application that never requests the keyboard never links it from the poll. */
	static var keyboardRead:Null<Void->Void> = null;

	static var mouseService:Null<Mouse> = null;

	/** The platform's mouse, created with the mouse: its cursor and lock. */
	public static var mouseAdapter:Null<helix.platform.IMouse> = null;

	/** Whether the mouse is over the window, from its moves and its leaving. */
	public static var cursorOnScreen = false;

	static var touchService:Null<Touch> = null;
	static var gamepadsService:Null<Gamepads> = null;

	/** Whether the window was closed (`close`). */
	public static var closed = false;

	/** The platform's gamepads, created with the gamepads: their vibration and mappings. */
	public static var gamepadsAdapter:Null<helix.platform.IGamepads> = null;

	static var gesturesService:Null<Gestures> = null;
	// The devices created so far, polled each frame; through IPollable, so a device never requested isn't linked.
	static final devices:Array<IPollable> = [];

	/** Creates the system, then calls the application's `main`.

		@param main  The application's `main`. */
	public static function boot(main:Void->Void):Void {
		#if js
		system = new helix.platform.adapters.system.dom.DomSystemAdapter();
		#else
		system = new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter();
		#end
		var frames = system.getOption("quit_after_frame");
		if (frames != null)
			framesLeft = Std.parseInt(frames);
		#if helix_raylib_frame_stats
		var measured = system.getOption("frame_stats");
		if (measured != null) {
			var at = measured.split(",");
			statsFrom = Std.parseInt(at[0]);
			statsTo = Std.parseInt(at[1]);
			#if js
			// tools/capture_page.cjs waits on a null result until it contains one.
			js.Syntax.code("window.helixResult = null");
			#end
		}
		#end
		main();
	}

	/** The asset hosts the build sets (`-D helix-raylib-asset-hosts`), as its list reads, null without one. Set as the application
		starts. */
	public static var builtHosts:Null<String> = null;

	/** The asset hosts the application sets (`SetAssetHosts`), null until it does. */
	public static var programHosts:Null<Array<String>> = null;

	/** Returns the asset hosts in use, in the order they are queried, the first of these that is set: the option `asset_hosts`, the
		application's (`SetAssetHosts`), the build's (`-D helix-raylib-asset-hosts`), and the default, natively `../web` beside the
		application's directory, in a page the page's own directory.

		@param out  Optional. The array to populate and return.
		@return  The hosts: each a URL, or a directory relative to the application's. */
	public static function assetHosts(?out:Array<String>):Array<String> {
		if (out == null)
			out = [];
		else
			out.resize(0);
		var option = system == null ? null : system.getOption("asset_hosts");
		var list = option != null && option != "" ? option : programHosts == null ? builtHosts : null;
		if (list != null) {
			for (host in list.split(","))
				if (host.trim() != "")
					out.push(host.trim());
		} else if (programHosts != null) {
			for (host in programHosts)
				out.push(host);
		} else
			out.push(#if js "" #else "../web" #end);
		return out;
	}

	/** Returns whether an asset host is a URL, fetched over HTTP, rather than a directory.

		@param host  The host.
		@return  True for `http://...` and `https://...`. */
	public static function isUrlHost(host:String):Bool
		return host.startsWith("http://") || host.startsWith("https://");

	// Whether `loading` created the assets, over the hosts. False while a test's own sources stand in (`setFiles`), which remain
	// unchanged when the hosts are set.
	static var hosted = false;

	// The sources queried before the hosts, whatever the hosts become: the data directory, the files passed in and dropped, and the load
	// callback's.
	static var fixedSources:Array<helix.services.assets.AssetSource> = [];

	// The HTTP client the URL hosts' files are fetched through, created with the first of them and polled from then on.
	static var http:Null<helix.platform.IHttp> = null;

	#if !js
	// Each directory host's file system, by its directory, created once and polled from then on, so a read in flight as the hosts are
	// set is completed.
	static final hostDirectories = new Map<String, IFileSystem>();
	#end

	// The application's cache of its URL hosts' files, created at its first use and polled from then on, whatever the hosts become.
	static var cache:Null<IFileSystem> = null;

	/** Returns the file system of the application's cache, which each URL host's fetched files are stored in. Natively it is the directory
		`assets` of the application's cache directory, and in a page the store the cache directory names. */
	public static function cacheFiles():IFileSystem {
		if (cache == null) {
			#if js
			cache = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getCacheDirectory()});
			#else
			cache = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({
				directory: haxe.io.Path.join([system.getCacheDirectory(), "assets"])
			});
			#end
			polled.push(cache);
		}
		return cache;
	}

	/** Creates what loads the application's files, once, over the asset hosts (`assetHosts`): the data directory first, written to, then
		files dropped on the window and passed in, then each host in order. A URL's files are fetched and stored in the application's
		cache. Natively a directory's are read in place, and the directories after a URL are its shipped files, recognized by their
		manifests. In a page a directory is fetched from the page's server. What decodes images is `imaging`'s, so an application loading
		only sounds or text never links an image decoder. */
	public static function loading():Void {
		if (assets != null)
			return;
		var callback = new CallbackFiles();
		memory = new MemoryFiles();
		#if js
		data = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getDataDirectory()});
		#else
		data = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: system.getDataDirectory()});
		#end
		polled.push(callback);
		polled.push(memory);
		polled.push(data);
		fixedSources = [
			new FileSystemSource(data, true),
			new FileSystemSource(memory),
			new FileSystemSource(callback)
		];
		assets = new HostAssets(fixedSources.concat(hostSources()));
		saved = new Assets([new FileSystemSource(data, true)]);
		hosted = true;
		polled.push(assets);
		polled.push(saved);
		#if !js
		closing.push(() -> while (writing > 0) {
			pollAll();
			Sys.sleep(.001);
		});
		#end
	}

	// Creates a source for each asset host (`assetHosts`), in order, and lists the directory hosts' file systems in `shipped`. What a
	// source is read through is polled from then on.
	static function hostSources():Array<helix.services.assets.AssetSource> {
		var hosts = assetHosts(),
			sources:Array<helix.services.assets.AssetSource> = [];
		shipped.resize(0);
		#if js
		var copies:Null<RevalidateCache> = null;
		for (host in hosts) {
			if (copies == null)
				copies = new RevalidateCache(cacheFiles());
			sources.push(new ServerSource(isUrlHost(host) ? host : system.getApplicationDirectory() + host, httpClient(), copies));
		}
		#else
		var directories:Array<Null<IFileSystem>> = [];
		for (host in hosts) {
			if (isUrlHost(host)) {
				directories.push(null);
				continue;
			}
			var directory = haxe.io.Path.isAbsolute(host) ? host : haxe.io.Path.join([system.getApplicationDirectory(), host]);
			var files = hostDirectories.get(directory);
			if (files == null) {
				files = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: directory, readOnly: true});
				hostDirectories.set(directory, files);
				polled.push(files);
			}
			shipped.push(files);
			directories.push(files);
		}
		for (i in 0...hosts.length) {
			var files = directories[i];
			if (files != null) {
				sources.push(new FileSystemSource(files));
				continue;
			}
			var after = [
				for (j in i + 1...hosts.length)
					if (directories[j] != null) (directories[j] : IFileSystem)
			];
			sources.push(new ServerSource(hosts[i], httpClient(),
				after.length > 0 ? new helix.services.assets.ManifestCache(cacheFiles(), {shipped: after}) : new RevalidateCache(cacheFiles())));
		}
		#end
		return sources;
	}

	static function httpClient():helix.platform.IHttp {
		if (http == null) {
			#if js
			http = new helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter();
			#else
			http = new helix.platform.adapters.http.haxehttp.HaxeHttpAdapter();
			#end
			polled.push(http);
		}
		return http;
	}

	/** Creates the assets over a data directory and other sources, in place of `loading`'s, as a test provides fakes: the data directory
		first, written to, then the sources in order.

		@param data  The data directory, which the caller polls, as it polls the sources' file systems.
		@param sources  The sources read after it. */
	public static function setFiles(data:IFileSystem, sources:Array<helix.services.assets.AssetSource>):Void {
		Runtime.data = data;
		var first:Array<helix.services.assets.AssetSource> = [new FileSystemSource(data, true)];
		assets = new HostAssets(first.concat(sources));
		saved = new Assets([new FileSystemSource(data, true)]);
		polled.push(assets);
		polled.push(saved);
	}

	/** Sets the application's asset hosts (`SetAssetHosts`). Every load performed from now on queries them, through the same assets, so
		the sounds, the fonts, the images and the models read them too. A load in flight is completed by the hosts it was started over.
		The caller releases the files in memory first.

		@param hosts  The hosts, in the order they are queried: each a URL, or a directory relative to the application's. */
	public static function setAssetHosts(hosts:Array<String>):Void {
		programHosts = hosts.copy();
		if (hosted)
			assets.setSources(fixedSources.concat(hostSources()));
	}

	/** Lists the files stored in the application's cache under a directory of each URL host (`ListAssetCacheAsync`), whatever the hosts in
		use. Completes at a later poll.

		@param path  The directory, relative to each host. "" lists the whole cache.
		@param listed  Receives each file's name, relative to its host, and its host's URL, "" when it isn't recorded.
		@param failed  Receives why the cache can't be listed. */
	public static function listAssetCache(path:String, listed:Array<{fileName:String, host:String}>->Void, failed:String->Void):Void
		new helix.services.assets.StoredCopies(cacheFiles()).listCopies(keyOf(path), copies -> listed([
			for (copy in copies)
				{fileName: copy.path, host: copy.url.substr(0, copy.url.length - copy.path.length)}
		]), failed);

	/** Deletes every file stored in the application's cache (`ClearAssetCacheAsync`), whatever the hosts in use. Completes at a later
		poll.

		@param cleared  Called once the cache is empty.
		@param failed  Receives why the cache can't be emptied. */
	public static function clearAssetCache(cleared:Void->Void, failed:String->Void):Void
		new helix.services.assets.StoredCopies(cacheFiles()).clearCopies(cleared, failed);

	/** The files ensured in this run (`EnsureAssetAsync`), by their normalized paths: each in memory as its kind requires, a load of it
		completing at once. */
	public static final ensured = new Map<String, Bool>();

	/** The waves sound files' ensures decoded (`EnsureAssetAsync`), by their files' normalized paths, each load copying its own, until the
		file is released. */
	public static final waves = new Map<String, helix.raylib.Wave>();

	/** The models ensures loaded (`EnsureAssetAsync`), by their files' normalized paths: each the ensure's own load of the file, which
		retains the file's model (`Models.keep`) for every load to share, until the file is released. */
	public static final models3d = new Map<String, helix.raylib.Model>();

	/** The glTF files ensures read (`EnsureAssetAsync`), by their normalized paths, for their animations' loads. */
	public static final gltfFiles = new Map<String, helix.formats.gltf.GltfFile>();

	/** The TrueType and OpenType fonts ensures opened (`EnsureAssetAsync`), by their files' normalized paths: each the fonts service's
		opened font, rasterized during a load at the size it requests, until the file is released. */
	public static final openFonts = new Map<String, Int>();

	/** The BMFonts ensures read with their pages (`EnsureAssetAsync`), by their .fnt files' normalized paths, each load creating a font
		of its own from it, until the file is released. */
	public static final bmFonts = new Map<String, FontData>();

	/** The compiled shaders ensures read (`EnsureAssetAsync`), by their .shader files' normalized paths: each the value a load creates a
		shader from, until the file is released. */
	public static final compiledShaders = new Map<String, Dynamic>();

	/** The .mtl files ensures read with their textures (`EnsureAssetAsync`), by their normalized paths, each load creating materials of
		its own from it, until the file is released. */
	public static final materialLibraries = new Map<String, helix.formats.obj.MtlFile>();

	/** Creates what decodes the application's images, once, over the assets (`loading`): the platform's image decoder and the images
		over it. What reads models is `modelling`'s. */
	public static function imaging():Void {
		loading();
		if (decoding != null)
			return;
		#if js
		var imageDecoder = new helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter();
		#else
		var imageDecoder = new helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter();
		#end
		polled.push(imageDecoder);
		decoding = new helix.services.images.Images(imageDecoder, assets);
		polled.push(decoding);
	}

	/** Creates what reads the application's models, once, over the assets and the images (`modelling`). */
	public static function modelling():Void {
		imaging();
		if (models == null)
			models = new helix.services.models.Models(assets, decoding);
	}

	/** The files being written to the data directory (`write`), which closing the window waits for natively. */
	public static var writing = 0;

	/** Writes a file to the data directory through the assets, and stores its bytes in `files`, so a load of it after reads them at
		once. Completes at a later poll.

		@param path  The file, as the application named it.
		@param bytes  Its bytes.
		@param written  Called once it is written.
		@param failed  Receives why it wasn't. */
	public static function write(path:String, bytes:Bytes, written:Void->Void, failed:String->Void):Void {
		loading();
		writing++;
		assets.write(path, bytes, () -> {
			writing--;
			files.set(keyOf(path), bytes);
			written();
		}, error -> {
			writing--;
			failed(error);
		});
	}

	/** Returns the first asset host's root, as `GetApplicationDirectory` returns it: the host's URL, or natively its directory, ending in
		`/`; "./" in a page whose files are beside it, and without a host. */
	public static function applicationDirectory():String {
		var hosts = assetHosts();
		#if js
		return hosts.length > 0 && isUrlHost(hosts[0]) ? hostRoot(hosts[0]) : "./";
		#else
		return hosts.length > 0 ? hostRoot(hosts[0]) : "./";
		#end
	}

	/** Returns an asset host's root, ending in `/`: a URL as it is, natively a directory's full path, and in a page a directory beside
		the page's.

		@param host  The host, as `assetHosts` lists it.
		@return  Its root. */
	public static function hostRoot(host:String):String {
		if (isUrlHost(host) || system == null)
			return haxe.io.Path.addTrailingSlash(host);
		#if js
		return haxe.io.Path.addTrailingSlash(system.getApplicationDirectory() + host);
		#else
		var directory = haxe.io.Path.isAbsolute(host) ? host : haxe.io.Path.join([system.getApplicationDirectory(), host]);
		return haxe.io.Path.addTrailingSlash(haxe.io.Path.normalize(directory));
		#end
	}

	/** Returns the key a file is stored in memory by: a path relative to an asset host's root, a leading `GetApplicationDirectory()`
		removed, its `.` and `..` followed, so two spellings of one file share it. An absolute path retains its leading `/`, and a path
		climbing above the root retains a leading `..`.

		@param path  The file, as the application named it.
		@return  Its key. */
	public static function keyOf(path:String):String {
		if (system != null) {
			var application = applicationDirectory();
			if (application != "./" && path.startsWith(application))
				path = path.substr(application.length);
		}
		var absolute = path.startsWith("/");
		if (path.indexOf(".") < 0 && path.indexOf("//") < 0 && !path.endsWith("/"))
			return path;
		var parts:Array<String> = [];
		for (part in path.split("/")) {
			if (part == "" || part == ".")
				continue;
			if (part != "..")
				parts.push(part);
			else if (parts.length > 0)
				parts.pop();
			else if (!absolute)
				return "../" + path;
		}
		return (absolute ? "/" : "") + parts.join("/");
	}

	/** Loads a file into memory as bytes, in `files`, under its key (`keyOf`). Completes at a later poll, never during the call. It
		doesn't decode anything, so an application loading text or data never links an image decoder; `fetchImage` is for an image file.

		@param path  The file, as the application named it, which the assets are passed and the log names.
		@param done  Receives whether it was loaded, and why not when it wasn't.
		@param asking  Whether the call queries the file (`FileExists`) rather than loads it. A file that isn't there is then logged as
			information, where a load's caller warns. */
	public static function fetch(path:String, done:Null<String>->Void, asking = false):Void {
		loading();
		var key = keyOf(path);
		if (files.exists(key)) {
			later(() -> done(null));
			return;
		}
		// Named before it's requested, so a file that isn't there (a page's 404, which the browser reports without naming the
		// application's call) can be identified from the log.
		if (asking)
			log(2, 'FILEIO: [$path] Checking whether the file exists');
		else
			log(3, 'FILEIO: [$path] Loading');
		assets.read(path, bytes -> {
			// The file's bytes are stored too, for LoadFileDataAsync; an image's are small beside its pixels.
			files.set(key, bytes);
			done(null);
		}, error -> {
			if (asking) {
				// The assets' failure starts with the path, which the line already names.
				var reason = StringTools.startsWith(error, '$path: ') ? error.substr(path.length + 2) : error;
				log(3, 'FILEIO: [$path] ${reason.charAt(0).toUpperCase()}${reason.substr(1)}');
			}
			done(error);
		});
	}

	/** Loads an image file into memory: its bytes in `files` and, for a PNG, JPEG, BMP or TGA file, its pixels decoded for the GPU in
		`pictures`, under its key (`keyOf`). Any other file is loaded as `fetch` does. Completes at a later poll, never during the call.

		@param path  The file, as the application named it.
		@param done  Receives whether it was loaded, and why not when it wasn't. */
	public static function fetchImage(path:String, done:Null<String>->Void):Void {
		var lower = path.toLowerCase();
		if (!(lower.endsWith(".png") || lower.endsWith(".jpg") || lower.endsWith(".jpeg") || lower.endsWith(".bmp") || lower.endsWith(".tga"))) {
			fetch(path, done);
			return;
		}
		loading();
		imaging();
		var key = keyOf(path);
		if (pictures.exists(key) || images.exists(key)) {
			later(() -> done(null));
			return;
		}
		function decode():Void
			decoding.decodeForGpu(files.get(key), decoded -> {
				pictures.set(key, decoded);
				done(null);
			}, error -> done('$path: $error'));
		if (files.exists(key)) {
			decode();
			return;
		}
		fetch(path, error -> error != null ? done(error) : decode());
	}

	/** The least level `log` writes, as `SetTraceLogLevel` sets it: raylib's LOG_INFO (3) until set. */
	public static var logLevel = 3;

	/** The application's log, as `SetTraceLogCallback` sets it, or null for helix-raylib's. */
	public static var logCallback:Null<(level:Int, text:String) -> Void> = null;

	/** Writes a message at one of raylib's levels (LOG_*): through the application's callback, or as raylib labels them.

		@param level  The level.
		@param text  The message. */
	public static function log(level:Int, text:String):Void {
		if (level < logLevel)
			return;
		if (logCallback != null) {
			logCallback(level, text);
			return;
		}
		var label = ["", "TRACE", "DEBUG", "INFO", "WARNING", "ERROR", "FATAL"][level < 7 ? level : 4];
		// The line alone, as raylib prints it: a trace without a position starts "??" natively.
		#if js
		js.Browser.console.log('$label: $text');
		#else
		Sys.println('$label: $text');
		#end
	}

	/** Calls a function at the next poll: an answer that is ready now, delivered later, as every answer is.

		@param f  The function. */
	public static function later(f:Void->Void):Void {
		waiting.push(f);
	}

	static var waiting:Array<Void->Void> = [];

	/** Returns a file's bytes, as the application's load callback returns them or an async load retrieved them.

		@param path  The file.
		@return  Its bytes, or null when it isn't in memory. */
	public static function file(path:String):Null<Bytes> {
		if (CallbackFiles.load != null) {
			var given = CallbackFiles.load(path);
			if (given != null)
				return given;
		}
		return files.get(path);
	}

	/** Returns an image file an async load decoded.

		@param key  The file's path.
		@return  The image, or null when it isn't in memory. */
	public static function image(key:String):Null<ImageData> {
		var image = images.get(key);
		if (image == null) {
			// Its pixels from the picture, read once and retained, as a load of the file retrieved it for the GPU.
			var picture = pictures.get(key);
			if (picture != null)
				images.set(key, image = new ImageData(key, picture.width, picture.height, picture.pixels()));
		}
		return image;
	}

	/** Returns a file's image decoded for the GPU, while it is in memory: from its load until its texture is created
		(`Textures.handle`), or until it is released (`forgetPicture`).

		@param path  The file.
		@return  The image, or null. */
	public static function picture(path:String):Null<helix.platform.IDecodedImage>
		return pictures.get(path);

	/** Releases a file's image decoded for the GPU, freeing it: its texture is created, or it isn't required. A load of the file again
		decodes its bytes again.

		@param path  The file. */
	public static function forgetPicture(path:String):Void {
		var picture = pictures.get(path);
		if (picture == null)
			return;
		pictures.remove(path);
		picture.dispose();
	}

	/** Opens the window, with the graphics and the events.

		@param width  The window's width, natively.
		@param height  The window's height, natively.
		@param title  The window's title. */
	public static function open(width:Int, height:Int, title:String):Void {
		// SetConfigFlags' hints, as raylib reads them: 4 samples for FLAG_MSAA_4X_HINT, and natively a window opened with vsync only for
		// FLAG_VSYNC_HINT, raylib's default off.
		var flags = helix.raylib.modules.RCore.configFlags;
		var samples = flags & helix.raylib.Raylib.FLAG_MSAA_4X_HINT != 0 ? 4 : 1;
		var transparent = flags & helix.raylib.Raylib.FLAG_WINDOW_TRANSPARENT != 0;
		#if js
		// The page draws at the canvas's logical size, as raylib's web build does, unless FLAG_WINDOW_HIGHDPI requests the device's
		// ratio.
		window = new helix.platform.adapters.window.dom.DomWindowAdapter({
			canvasId: "canvas",
			maxPixelRatio: flags & helix.raylib.Raylib.FLAG_WINDOW_HIGHDPI != 0 ? Math.POSITIVE_INFINITY : 1
		});
		eventsAdapter = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		events = early = new EarlyEvents(eventsAdapter, graphicsLost, graphicsRestored);
		graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({
			canvasId: "canvas",
			msaaSampleCount: samples,
			transparent: transparent
		});
		#else
		var vsync = flags & helix.raylib.Raylib.FLAG_VSYNC_HINT != 0;
		#if sdl_gpu
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({
			graphics: Gpu,
			msaaSampleCount: samples,
			vsync: vsync,
			transparent: transparent
		});
		graphics = new helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter();
		#else
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({
			graphics: Gl,
			msaaSampleCount: samples,
			vsync: vsync,
			transparent: transparent
		});
		graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		#end
		eventsAdapter = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		events = early = new EarlyEvents(eventsAdapter, graphicsLost, graphicsRestored);
		window.requestSize(width, height);
		// The exit key closes a native window, as raylib's does; a page doesn't have one.
		keyboard();
		#end
		window.title = title;
		// The device, in rlgl's lines as it writes them when the window opens; a graphics API other than GL names itself.
		var device = graphics.device;
		log(helix.raylib.Raylib.LOG_INFO, 'GL: ${device.api == "OpenGL" || device.api == "WebGL 2" ? "OpenGL" : device.api} device information:');
		log(helix.raylib.Raylib.LOG_INFO, '    > Vendor:   ${device.vendor}');
		log(helix.raylib.Raylib.LOG_INFO, '    > Renderer: ${device.renderer}');
		log(helix.raylib.Raylib.LOG_INFO, '    > Version:  ${device.version}');
		log(helix.raylib.Raylib.LOG_INFO, '    > GLSL:     ${device.shadingLanguage}');
		frame = new Frame(graphics);
		screen = new helix.services.window.Window(window, events);
		devices.push(screen);
		time = new Time(system);
		// raylib's frame time isn't capped: a frame that lasted a second reports so.
		time.maxDelta = Math.POSITIVE_INFINITY;
		pollEvents();
		time.poll();
	}

	/** Returns the keyboard, created when first requested. */
	public static function keyboard():Keyboard {
		if (keyboardService == null) {
			#if js
			var adapter = new helix.platform.adapters.keyboard.dom.DomKeyboardAdapter({events: cast eventsAdapter});
			// In a page, the keys are the page's again once the window closes.
			closing.push(() -> adapter.dispose());
			keyboardService = new Keyboard(events, adapter);
			#else
			keyboardService = new Keyboard(events, new helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapter({events: cast eventsAdapter}));
			#end
			devices.push(keyboardService);
			var made = keyboardService;
			keyboardRead = () -> {
				for (key in made.pressedKeys)
					keysPressed.push(key);
				for (c in new haxe.iterators.StringIteratorUnicode(made.text))
					charsPressed.push(c);
			}
		}
		return keyboardService;
	}

	/** Enables typed text, so the characters typed arrive in `charsPressed`; raylib reads them always, helix-raylib once requested, as a
		phone displays its keyboard while text is on. */
	public static function typing():Void {
		keyboard().textInput = true;
	}

	/** Returns the mouse, created when first requested, with the touch, as raylib treats the first finger as the mouse. */
	public static function mouse():Mouse {
		if (mouseService == null) {
			#if js
			mouseAdapter = new helix.platform.adapters.mouse.dom.DomMouseAdapter({events: cast eventsAdapter});
			closing.push(() -> mouseAdapter.dispose());
			#else
			mouseAdapter = new helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapter({events: cast eventsAdapter});
			#end
			mouseService = new Mouse(events, mouseAdapter);
			devices.push(mouseService);
			touch();
			// raylib's gestures read the mouse and the fingers from the start, so they are created with them.
			gesturesService = new Gestures(events, window, system);
			devices.push(gesturesService);
		}
		return mouseService;
	}

	/** Returns the touch, created when first requested. */
	public static function touch():Touch {
		if (touchService == null) {
			#if js
			var adapter = new helix.platform.adapters.touch.dom.DomTouchAdapter({events: cast eventsAdapter});
			closing.push(() -> adapter.dispose());
			touchService = new Touch(events, adapter);
			#else
			touchService = new Touch(events, new helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter({events: cast eventsAdapter}));
			#end
			devices.push(touchService);
		}
		return touchService;
	}

	/** Returns the gestures, created with the mouse and touch whose events they read. */
	public static function gestures():Gestures {
		mouse();
		return gesturesService;
	}

	/** Returns the fonts service, created when first requested, over the platform's font rasterizer, the assets and the images. A
		.fnt is read through `FontAssets`, without its distance field's line, as raylib reads one. */
	public static function fonts():helix.services.fonts.Fonts {
		imaging();
		if (fontsService == null) {
			if (fontRasterizer == null) {
				#if js
				fontRasterizer = new helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter();
				#else
				fontRasterizer = new helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter();
				#end
				polled.push(fontRasterizer);
			}
			fontsService = new helix.services.fonts.Fonts(fontRasterizer, new FontAssets(assets), decoding);
		}
		return fontsService;
	}

	static var fontsService:Null<helix.services.fonts.Fonts> = null;
	static var fontRasterizer:Null<helix.platform.IFontRasterizer> = null;

	/** Returns the screenshots, created over the graphics when first requested: the frame reads them back as each frame ends
		(`Frame.ended`). */
	public static function screenshots():helix.services.screenshots.Screenshots {
		if (screenshotsService == null) {
			var made = new helix.services.screenshots.Screenshots(graphics);
			screenshotsService = made;
			frame.ended.push(made.frameEnded);
		}
		return screenshotsService;
	}

	static var screenshotsService:Null<helix.services.screenshots.Screenshots> = null;

	/** The screenshots `TakeScreenshot` requested that aren't written or refused yet: `EndDrawing` returns once there aren't any,
		and `close` refuses those left. */
	public static final screenshotsAsked:Array<{fileName:String}> = [];

	#if js
	/** Returns what delivers a page's screenshots as downloads, created when first requested. */
	public static function exporter():helix.platform.IExport {
		if (exportAdapter == null)
			exportAdapter = new helix.platform.adapters.export.download.DownloadExportAdapter();
		return exportAdapter;
	}

	static var exportAdapter:Null<helix.platform.IExport> = null;
	#end

	/** Returns the system's clipboard, created when first requested. */
	public static function clipboard():helix.platform.IClipboard {
		if (clipboardAdapter == null) {
			#if js
			clipboardAdapter = new helix.platform.adapters.clipboard.dom.DomClipboardAdapter();
			#else
			clipboardAdapter = new helix.platform.adapters.clipboard.sdl3.Sdl3ClipboardAdapter();
			#end
		}
		return clipboardAdapter;
	}

	static var clipboardAdapter:Null<helix.platform.IClipboard> = null;

	/** Returns the gamepads, created when first requested, without a dead zone, as raylib's axes don't have one. */
	public static function gamepads():Gamepads {
		if (gamepadsService == null) {
			#if js
			gamepadsAdapter = new helix.platform.adapters.gamepads.dom.DomGamepadsAdapter({events: cast eventsAdapter});
			closing.push(() -> gamepadsAdapter.dispose());
			#else
			gamepadsAdapter = new helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapter({events: cast eventsAdapter});
			#end
			gamepadsService = new Gamepads(events, gamepadsAdapter);
			gamepadsService.deadZone = 0;
			devices.push(gamepadsService);
		}
		return gamepadsService;
	}

	/** Sets the gamepads to read through a gamepad standing in front of the platform's, as a virtual gamepad does
		(`EnableVirtualGamepad`). The gamepads are created again over it, and it's polled after the touch and before the gamepads.

		@param gamepad  The gamepad the gamepads read.
		@param poller  What updates the gamepad each frame. */
	public static function standInFront(gamepad:helix.platform.IGamepads, poller:IPollable):Void {
		touch();
		devices.remove(gamepads());
		gamepadsService = new Gamepads(events, gamepad);
		gamepadsService.deadZone = 0;
		devices.push(poller);
		devices.push(gamepadsService);
	}

	/** Returns the tilt, created when first requested. Only the tilt's functions request it, so an application that never calls one
		doesn't link any tilt adapter. */
	public static function tilt():helix.services.input.Tilt {
		if (tiltService == null) {
			#if js
			var adapter = new helix.platform.adapters.tilt.dom.DomTiltAdapter({events: cast eventsAdapter});
			closing.push(() -> adapter.dispose());
			tiltService = new helix.services.input.Tilt(events, adapter);
			#else
			tiltService = new helix.services.input.Tilt(events, new helix.platform.adapters.tilt.sdl3.Sdl3TiltAdapter({events: cast eventsAdapter}));
			#end
			// Polled first: a virtual gamepad's tilt stick reads it the same frame.
			devices.unshift(tiltService);
		}
		return tiltService;
	}

	/** Gets the tilt once a tilt function has created it (`tilt`), or null before. A virtual gamepad's tilt stick reads it. */
	public static var tiltService(default, null):Null<helix.services.input.Tilt>;

	/** Adds what executes as each frame ends, before the frame is drawn (`ending`), after what executes there already.

		@param f  What executes. */
	public static function endingFrame(f:Void->Void):Void {
		var before = ending;
		ending = before == null ? f : () -> {
			before();
			f();
		};
	}

	/** Draws the frame, presents it, waits out the rest of the frame natively, as raylib does, and reads the next frame's input. With
		`-D helix-raylib-custom-frame-control`, raylib's `SUPPORT_CUSTOM_FRAME_CONTROL`, it only draws the frame: `SwapScreenBuffer`
		presents it and `PollInputEvents` reads the input. The input recorded for automation is recorded first, as raylib's is. In a page
		the wait is the application's own, between `showFrame` and `countFrame` (`frameWait`). */
	@:helix.raylib.waits
	public static function endFrame():Void {
		showFrame();
		#if !js
		// The screenshots TakeScreenshot requested are written, or refused, before EndDrawing returns.
		while (screenshotsAsked.length > 0) {
			pollAnswers();
			if (screenshotsAsked.length > 0)
				Sys.sleep(.0005);
		}
		#end
		#if (!js && !helix_raylib_custom_frame_control)
		wait();
		#end
		countFrame();
	}

	/** Draws the frame and presents it, the first part of `endFrame`. */
	public static function showFrame():Void {
		if (ending != null)
			ending();
		#if helix_raylib_custom_frame_control
		frame.draw(window.framebufferWidth, window.framebufferHeight, false);
		#else
		frame.draw(window.framebufferWidth, window.framebufferHeight, true);
		#end
	}

	/** Counts the frame presented and reads the next frame's input, the last part of `endFrame`. */
	public static function countFrame():Void {
		frames++;
		if (framesLeft > 0 && --framesLeft == 0)
			shouldClose = true;
		#if helix_raylib_frame_stats
		measureFrames();
		#end
		#if !helix_raylib_custom_frame_control
		poll();
		#end
	}

	#if js
	/** In a page, the wait `EndDrawing` performs: resolves at the browser's next frame, or the first one the time's target
		(`SetTargetFPS`) allows.

		@return  A promise of the frame. */
	@:helix.raylib.waits
	public static function frameWait():js.lib.Promise<Dynamic> {
		return new js.lib.Promise((resolve, _) -> {
			var frame:Float->Void = null;
			frame = _ -> {
				// The screenshots TakeScreenshot requested are written, or refused, before EndDrawing returns.
				if (screenshotsAsked.length > 0) {
					pollAnswers();
					if (screenshotsAsked.length > 0) {
						requestFrame(frame);
						return;
					}
				}
				// A frame offered while the GPU is behind is skipped.
				if (graphics != null && !graphics.canBeginFrame()) {
					requestFrame(frame);
					return;
				}
				// A frame the target rate doesn't have room for is skipped, with a millisecond's slack for the display's jitter.
				var now = system.getTime();
				var frameTarget = time.targetDelta;
				if (frameTarget > 0 && now < frameDue - .001) {
					requestFrame(frame);
					return;
				}
				// The next is due a target after this one was: from now when it arrived early or far behind, so the error doesn't
				// accumulate either way.
				frameDue = (now < frameDue || now - frameDue > frameTarget ? now : frameDue) + frameTarget;
				unframed = 0;
				resolve(null);
			};
			requestFrame(frame);
		});
	}

	/** In a page, the wait a load performs: submits the request, and resolves when the request completes, polling the services
		meanwhile.

		@param ask  Submits the request, receiving what to call with the answer.
		@return  A promise of the answer. */
	@:helix.raylib.waits
	public static function answered<T>(ask:(T->Void)->Void):js.lib.Promise<T> {
		return new js.lib.Promise((resolve, _) -> {
			var done = false;
			ask(value -> {
				done = true;
				resolve(value);
			});
			var pump:Void->Void = null;
			pump = () -> {
				if (done)
					return;
				pollAnswers();
				if (!done)
					haxe.Timer.delay(pump, 0);
			};
			haxe.Timer.delay(pump, 0);
		});
	}

	/** In a page, the wait a call without a value performs (a write): submits the request, and resolves when the request reports it is
		done.

		@param ask  Submits the request, receiving what to call once it is done.
		@return  A promise of its end. */
	@:helix.raylib.waits
	public static function finished(ask:(Void->Void)->Void):js.lib.Promise<Dynamic> {
		return answered((answer:Dynamic->Void) -> ask(() -> answer(null)));
	}
	#else

	/** Natively, the wait a call without a value performs (a write): submits the request, and returns once the request reports it is
		done.

		@param ask  Submits the request, receiving what to call once it is done. */
	@:helix.raylib.waits
	public static function finished(ask:(Void->Void)->Void):Void {
		answered((answer:Dynamic->Void) -> ask(() -> answer(null)));
	}

	/** Natively, the wait a load performs: submits the request, and returns the answer, polling the services until it arrives.

		@param ask  Submits the request, receiving what to call with the answer.
		@return  The answer. */
	@:helix.raylib.waits
	public static function answered<T>(ask:(T->Void)->Void):T {
		var done = false;
		var answer:Null<T> = null;
		ask(value -> {
			answer = value;
			done = true;
		});
		while (!done) {
			pollAnswers();
			if (!done)
				Sys.sleep(.0005);
		}
		return answer;
	}
	#end

	#if helix_raylib_frame_stats
	/** The frames `-D helix-raylib-frame-stats` records, from the `frame_stats` option (`--frame_stats=120,1200`): recording starts as
		frame `statsFrom` ends, and stops as frame `statsTo` ends, printing the stats as one line and closing the window; 0 when not
		provided. */
	public static var statsFrom = 0;

	public static var statsTo = 0;

	// Starts and stops the recording at its frames: the stats printed as `frame_stats` and a JSON object, and in a page also stored in
	// window.helixResult.
	static function measureFrames():Void {
		if (statsTo <= 0)
			return;
		// The frames before are timed too, so the first one recorded has its start.
		if (frames < statsFrom)
			@:privateAccess helix.raylib.modules.RDebug.hook();
		else if (frames == statsFrom) {
			// Frame statsFrom's EndDrawing has just counted, so the recording's first frame starts there: frames statsFrom + 1 to
			// statsTo are recorded.
			helix.raylib.modules.RDebug.StartFrameStatsRecording();
			@:privateAccess helix.raylib.modules.RDebug.recordingStarts = false;
		} else if (frames == statsTo) {
			var s = helix.raylib.modules.RDebug.StopFrameStatsRecording();
			var json = '{"frames":${s.frames},"fps":${s.fps},"meanFrameTime":${s.meanFrameTime},"p95FrameTime":${s.p95FrameTime},'
				+ '"slowestFrameTime":${s.slowestFrameTime},"drawCalls":${s.drawCalls},"triangles":${s.triangles},'
				+ '"stateChanges":${s.stateChanges},"gpuTextureBytes":${s.gpuTextureBytes},"gpuBufferBytes":${s.gpuBufferBytes},'
				+ '"memoryBytes":${s.memoryBytes}}';
			#if js
			js.Syntax.code("console.log({0})", "frame_stats " + json);
			js.Syntax.code("window.helixResult = JSON.parse({0})", json);
			#else
			Sys.println("frame_stats " + json);
			#end
			shouldClose = true;
		}
	}
	#end

	/** What executes as each frame ends, before it is drawn (`endingFrame`): automation's recording of the frame's input, a virtual
		gamepad drawn over the frame; null while there isn't anything to execute. */
	public static var ending:Null<Void->Void> = null;

	/** The input automation plays into, which the input functions read once automation is used, or null before. */
	public static var played:Null<PlayedInput> = null;

	/** What updates the input that automation plays into after each poll, or null while automation isn't used. */
	public static var mirroring:Null<Void->Void> = null;

	/** Whether a native poll waits for an event, as `EnableEventWaiting` sets. */
	public static var eventWaiting = false;

	// How long a native poll waiting for an event sleeps at most before it polls the platform and the services again.
	static inline final EVENT_WAIT_SLICE = .05;

	/** Waits, as raylib's `WaitTime` does: natively a sleep for most of the time, then a spin for the last twentieth, as a sleep can
		overshoot; in a page a spin alone, as emscripten's is, so other code doesn't execute until it ends.

		@param seconds  How long. */
	public static function sleep(seconds:Float):Void {
		if (seconds <= 0)
			return;
		// Before InitWindow there isn't a system yet, and the clock is Haxe's, as raylib's WaitTime waits before a window too.
		var clock = system == null ? haxe.Timer.stamp : system.getTime;
		var until = clock() + seconds;
		#if !js
		Sys.sleep(seconds * .95);
		#end
		while (clock() < until) {}
	}

	#if !js
	// raylib's frame wait: what remains of the frame the time aims for.
	static function wait():Void {
		sleep(time.getRemaining());
	}
	#end

	/** Polls the platform and the services, reads the frame's events, then the time. Natively, while `eventWaiting`, it waits for an
		event first, polling the platform and the services meanwhile, as raylib's waits; a page can't wait, so it never does there, as
		raylib's web build doesn't. */
	public static function poll():Void {
		pollEvents();
		#if !js
		while (eventWaiting && events.events.length == 0 && !shouldClose) {
			events.wait(EVENT_WAIT_SLICE);
			pollEvents();
		}
		#end
		if (mirroring != null)
			mirroring();
		time.poll();
	}

	// Polls the platform and the services, then reads the frame's events.
	static function pollEvents():Void {
		pollAnswers();
		events.poll();
		keysPressed.resize(0);
		charsPressed.resize(0);
		for (event in events.events)
			switch event {
				case CloseRequested:
					shouldClose = true;
				case Hidden:
					hidden = true;
				case Shown:
					hidden = false;
				case MouseMove(_, _):
					cursorOnScreen = true;
				case MouseLeave:
					cursorOnScreen = false;
				case FilesDropped(count):
					if (dropping != null)
						dropping(count);
				case _:
			}
		for (device in devices)
			device.poll();
		if (keyboardRead != null)
			keyboardRead();
		#if !js
		if (exitKey != 0 && keyboardService.isKeyPressed(cast exitKey))
			shouldClose = true;
		#end
	}

	// Polls the platform and the services, then delivers the results that were ready.
	static function pollAnswers():Void {
		pollAll();
		if (waiting.length > 0) {
			var now = waiting;
			waiting = [];
			for (f in now)
				f();
		}
	}

	static function pollAll():Void {
		for (p in polled)
			p.poll();
	}

	/** Begins a frame's drawing (`BeginDrawing`): a look at the events so far for the GPU's context lost or restored, acted on before
		the frame draws (`EarlyEvents`), the rest waiting for `poll`. */
	public static function beginDrawing():Void {
		if (early != null)
			early.peek();
	}

	/** The GPU's context is lost (`Event.GraphicsLost`): reported once. The platform accepts every call and doesn't draw anything until
		it is back, so everything else remains unchanged. */
	public static function graphicsLost():Void {
		log(3, "DISPLAY: GPU context lost: not drawing until it is restored");
	}

	/** What executes when the GPU's context is back (`graphicsRestored`), after the frame's own: the textures' and the meshes'
		(`Textures`, `Models`), each placed here when the application first creates one, so an application without them doesn't link any
		of theirs. */
	public static final restoring:Array<Void->Void> = [];

	/** The GPU's context is back (`Event.GraphicsRestored`): what the platform recreated retains its handles, and what it discarded (the
		frame's own, textures, meshes' buffers) is created again now or as it is next drawn (`Frame.graphicsRestored`, then `restoring`).
	 */
	public static function graphicsRestored():Void {
		log(3, "DISPLAY: GPU context restored: textures and meshes sent again as they are drawn");
		if (frame != null)
			frame.graphicsRestored();
		for (f in restoring)
			f();
	}

	/** Frees what was created, and closes the window where the application owns one. In a page, which an application can't close, the
		canvas is cleared and stays so, and the page's input is the page's again: the input adapters created are disposed (`closing`),
		removing their listeners and the styles they set. */
	public static function close():Void {
		// The screenshots TakeScreenshot requested without a frame ended since.
		for (asked in screenshotsAsked)
			log(4, 'TakeScreenshot: ${asked.fileName}: Screenshot could not be saved: Screenshots are generated during EndDrawing()');
		screenshotsAsked.resize(0);
		#if js
		// The canvas cleared, and an empty frame presented.
		if (frame != null) {
			frame.clear(0);
			frame.draw(window.framebufferWidth, window.framebufferHeight, true);
		}
		#end
		for (f in closing)
			f();
		if (frame != null)
			frame.dispose();
		if (graphics != null)
			graphics.dispose();
		if (events != null)
			events.dispose();
		closed = true;
		if (window != null && window.canClose())
			window.close();
	}
}
