import helix.platform.IFileSystem;
#if js
import helix.platform.IHttp;
#end
import helix.services.assets.Assets;
import helix.services.assets.FileSystemSource;
import helix.services.assets.RevalidateCache;
import helix.services.assets.ServerSource;
import helix.platform.IEvents;
import helix.platform.IGraphics;
import helix.platform.IPollable;
import helix.platform.ISystem;
import helix.platform.IWindow;

/** Demonstrates Assets: one file loaded by path, from the files the application ships natively and from beside the page in a page.

	The screen is grey until that happens, then green. The window, its events and the loop are the platform's, written out by hand, as an
	application manages them until the layer above the services does. The `quit_after_frame` option (`--quit_after_frame=60` natively,
	`?quit_after_frame=60` in a page) quits it after that frame. */
class Main {
	static inline final WAITING = 0xff1a1d26;
	static inline final DONE = 0xff2a9d4a;

	static var window:IWindow;
	static var events:IEvents;
	static var graphics:IGraphics;
	static var system:ISystem;
	static final polled:Array<IPollable> = [];
	static var color = WAITING;
	static var framesLeft = -1;
	#if js
	static var httpClient:IHttp;
	static var downloads:IFileSystem;
	#else
	static var shipped:IFileSystem;
	#end
	static var assets:Assets;

	static function main():Void {
		#if js
		window = new helix.platform.adapters.window.dom.DomWindowAdapter({canvasId: "canvas"});
		events = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({canvasId: "canvas"});
		system = new helix.platform.adapters.system.dom.DomSystemAdapter();
		#else
		window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gl});
		graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		events = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		system = new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter();
		#end
		window.title = "helix-services: assets";
		var frames = system.getOption("quit_after_frame");
		if (frames != null)
			framesLeft = Std.parseInt(frames);
		polled.push(events);
		setup();
		#if js
		var frame:Float->Void = null;
		frame = _ -> if (tick()) js.Browser.window.requestAnimationFrame(frame) else dispose();
		js.Browser.window.requestAnimationFrame(frame);
		#else
		while (tick()) {}
		dispose();
		#end
	}

	/** Creates the assets over the application's files, and loads one. */
	static function setup():Void {
		#if js
		httpClient = new helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter();
		downloads = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getCacheDirectory()});
		polled.push(httpClient);
		polled.push(downloads);
		assets = new Assets([
			new ServerSource(system.getApplicationDirectory() + "assets/", httpClient, new RevalidateCache(downloads))
		]);
		#else
		// The example stores one copy of its files for both builds, beside its page: a directory up from the application, then
		// web/assets.
		var files = haxe.io.Path.join([system.getApplicationDirectory(), "../web/assets"]);
		shipped = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: files, readOnly: true});
		polled.push(shipped);
		assets = new Assets([new FileSystemSource(shipped)]);
		#end
		polled.push(assets);
		assets.read("hello.txt", bytes -> {
			color = DONE;
			trace('loaded hello.txt: ${bytes.toString()}');
		});
	}

	/** Runs one frame: polls what responds later, then clears the screen to its color; false once the application should stop. */
	static function tick():Bool {
		for (pollable in polled)
			pollable.poll();
		for (event in events.events)
			switch event {
				case CloseRequested | GraphicsLost:
					return false;
				case _:
			}
		graphics.beginFrame(window.framebufferWidth, window.framebufferHeight, color);
		graphics.endFrame();
		graphics.present();
		return framesLeft < 0 || --framesLeft > 0;
	}

	/** Frees what was created, in the reverse order, and closes the window where the application owns one. */
	static function dispose():Void {
		assets.dispose();
		#if js
		downloads.dispose();
		httpClient.dispose();
		#else
		shipped.dispose();
		#end
		graphics.dispose();
		events.dispose();
		if (window.canClose())
			window.close();
	}
}
