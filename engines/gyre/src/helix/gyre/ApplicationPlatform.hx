package helix.gyre;

import helix.platform.IAudio;
import helix.platform.IAudioDecoder;
import helix.platform.IEvents;
import helix.platform.IFileSystem;
import helix.platform.IFontRasterizer;
import helix.platform.IGamepads;
import helix.platform.IGraphics;
import helix.platform.IImageDecoder;
import helix.platform.IKeyboard;
import helix.platform.IMouse;
import helix.platform.IPollable;
import helix.platform.ISystem;
import helix.platform.ITouch;
import helix.platform.IWindow;
import helix.services.assets.AssetSource;

/** The platform an `Application` is constructed over: the adapters of the target it runs on, or a test's fakes. */
@:noCompletion
@:allow(helix.gyre)
@:structInit
class ApplicationPlatform {
	final window:IWindow;
	final events:IEvents;
	final graphics:IGraphics;
	final system:ISystem;
	final keyboard:IKeyboard;
	final mouse:IMouse;
	final gamepads:IGamepads;
	final touch:ITouch;
	final output:IAudio;
	final audioDecoder:IAudioDecoder;
	final imageDecoder:IImageDecoder;
	final rasterizer:IFontRasterizer;
	// The file system the saves are written to: the user's data directory.
	final saveFiles:IFileSystem;
	// The sources the assets are read from, in order.
	final sources:Array<AssetSource>;
	// What the sources are read through (file systems, the HTTP client), polled each frame before the services.
	final polled:Array<IPollable>;

	// The adapters of the target the application is built for: the DOM's and WebGL2 in a page, SDL3's natively, drawing with GL, or with
	// SDL_GPU when built with `-D sdl_gpu`. Natively the assets are read from the application's directory, and in a page they are
	// fetched from the page's directory and stored in the application's cache.
	static function create():ApplicationPlatform {
		#if js
		var events = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		var window = new helix.platform.adapters.window.dom.DomWindowAdapter({canvasId: "canvas"});
		var graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({canvasId: "canvas"});
		var system = new helix.platform.adapters.system.dom.DomSystemAdapter();
		var http = new helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter();
		var cache = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getCacheDirectory()});
		var saveFiles = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getDataDirectory()});
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: system,
			keyboard: new helix.platform.adapters.keyboard.dom.DomKeyboardAdapter({events: events}),
			mouse: new helix.platform.adapters.mouse.dom.DomMouseAdapter({events: events}),
			gamepads: new helix.platform.adapters.gamepads.dom.DomGamepadsAdapter({events: events}),
			touch: new helix.platform.adapters.touch.dom.DomTouchAdapter({events: events}),
			output: new helix.platform.adapters.audio.webaudio.WebAudioAdapter(),
			audioDecoder: new helix.platform.adapters.audiodecoder.webaudio.WebAudioDecoderAdapter(),
			imageDecoder: new helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter(),
			rasterizer: new helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter(),
			saveFiles: saveFiles,
			sources: [
				new helix.services.assets.ServerSource(system.getApplicationDirectory(), http, new helix.services.assets.RevalidateCache(cache))
			],
			polled: [http, cache, saveFiles]
		};
		#elseif cpp
		#if sdl_gpu
		var window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gpu});
		var graphics = new helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter();
		#else
		var window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gl});
		var graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		#end
		var events = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		var system = new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter();
		var shipped = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({
			directory: system.getApplicationDirectory(),
			readOnly: true
		});
		var saveFiles = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: system.getDataDirectory()});
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: system,
			keyboard: new helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapter({events: events}),
			mouse: new helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapter({events: events}),
			gamepads: new helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapter({events: events}),
			touch: new helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter({events: events}),
			output: new helix.platform.adapters.audio.sdl3mixer.Sdl3MixerAudioAdapter(),
			audioDecoder: new helix.platform.adapters.audiodecoder.sdl3mixer.Sdl3MixerAudioDecoderAdapter(),
			imageDecoder: new helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter(),
			rasterizer: new helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter(),
			saveFiles: saveFiles,
			sources: [new helix.services.assets.FileSystemSource(shipped)],
			polled: [shipped, saveFiles]
		};
		#else
		throw "Gyre's application runs in a page (js) or natively (cpp)";
		#end
	}
}
