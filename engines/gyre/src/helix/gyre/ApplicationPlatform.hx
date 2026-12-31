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

/** The platform an `Application` is constructed over: the adapters of the target it runs on, or a test's fakes.

	The window, its events, its graphics and the system are constructed with the application. Each other adapter is constructed by the
	part that uses it, when that part is installed, so an application that doesn't use a part doesn't link its adapter. A test provides
	every adapter as a fake. */
@:noCompletion
@:allow(helix.gyre)
@:structInit
class ApplicationPlatform {
	static inline final UNSUPPORTED = "Gyre's application runs in a page (js) or natively (cpp)";

	final window:IWindow;
	final events:IEvents;
	final graphics:IGraphics;
	final system:ISystem;
	// What the sources and the saves are read through (file systems, the HTTP client), polled each frame before the services. A part
	// adds the adapters it constructs.
	final polled:Array<IPollable>;
	var keyboard:Null<IKeyboard> = null;
	var mouse:Null<IMouse> = null;
	var gamepads:Null<IGamepads> = null;
	var touch:Null<ITouch> = null;
	var output:Null<IAudio> = null;
	var audioDecoder:Null<IAudioDecoder> = null;
	var imageDecoder:Null<IImageDecoder> = null;
	var rasterizer:Null<IFontRasterizer> = null;
	// The file system the saves are written to: the user's data directory.
	var saveFiles:Null<IFileSystem> = null;
	// The sources the assets are read from, in order.
	var sources:Null<Array<AssetSource>> = null;

	// The adapters every application uses, of the target it is built for: the DOM's and WebGL2 in a page, SDL3's natively, drawing with
	// GL, or with SDL_GPU when built with `-D sdl_gpu`. A native window opens with the options' vsync. The screen is
	// drawn with one sample a pixel, as the layers' are the graphics settings' (SceneImages).
	static function create(options:ApplicationOptions):ApplicationPlatform {
		#if js
		var events = new helix.platform.adapters.events.dom.DomEventsAdapter({canvasId: "canvas"});
		var window = new helix.platform.adapters.window.dom.DomWindowAdapter({canvasId: "canvas", maxPixelRatio: options.maxPixelRatio});
		var graphics = new helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter({canvasId: "canvas", msaaSampleCount: 1});
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: new helix.platform.adapters.system.dom.DomSystemAdapter(),
			polled: []
		};
		#elseif cpp
		#if sdl_gpu
		var window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gpu, vsync: options.vsync, msaaSampleCount: 1});
		var graphics = new helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter();
		#else
		var window = new helix.platform.adapters.window.sdl3.Sdl3WindowAdapter({graphics: Gl, vsync: options.vsync, msaaSampleCount: 1});
		var graphics = new helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter();
		#end
		var events = new helix.platform.adapters.events.sdl3.Sdl3EventsAdapter();
		return {
			window: window,
			events: events,
			graphics: graphics,
			system: new helix.platform.adapters.system.sdl3.Sdl3SystemAdapter(),
			polled: []
		};
		#else
		throw UNSUPPORTED;
		#end
	}

	// The keyboard, the mouse and the gamepads, for the actions.
	function useInput():Void {
		useMouse();
		#if js
		var events:helix.platform.adapters.events.dom.DomEventsAdapter = cast this.events;
		if (keyboard == null)
			keyboard = new helix.platform.adapters.keyboard.dom.DomKeyboardAdapter({events: events});
		if (gamepads == null)
			gamepads = new helix.platform.adapters.gamepads.dom.DomGamepadsAdapter({events: events});
		#elseif cpp
		var events:helix.platform.adapters.events.sdl3.Sdl3EventsAdapter = cast this.events;
		if (keyboard == null)
			keyboard = new helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapter({events: events});
		if (gamepads == null)
			gamepads = new helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapter({events: events});
		#else
		if (keyboard == null || gamepads == null)
			throw UNSUPPORTED;
		#end
	}

	// The mouse, for the actions and the UI's pointer.
	function useMouse():Void {
		if (mouse != null)
			return;
		#if js
		mouse = new helix.platform.adapters.mouse.dom.DomMouseAdapter({events: cast events});
		#elseif cpp
		mouse = new helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapter({events: cast events});
		#else
		throw UNSUPPORTED;
		#end
	}

	// Touch, which adds its events to the frame's.
	function useTouch():ITouch {
		if (touch != null)
			return touch;
		#if js
		touch = new helix.platform.adapters.touch.dom.DomTouchAdapter({events: cast events});
		#elseif cpp
		touch = new helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter({events: cast events});
		#else
		throw UNSUPPORTED;
		#end
		return touch;
	}

	// The sound's output and its decoder.
	function useAudio():Void {
		#if js
		if (output == null)
			output = new helix.platform.adapters.audio.webaudio.WebAudioAdapter();
		if (audioDecoder == null)
			audioDecoder = new helix.platform.adapters.audiodecoder.webaudio.WebAudioDecoderAdapter();
		#elseif cpp
		if (output == null)
			output = new helix.platform.adapters.audio.sdl3mixer.Sdl3MixerAudioAdapter();
		if (audioDecoder == null)
			audioDecoder = new helix.platform.adapters.audiodecoder.sdl3mixer.Sdl3MixerAudioDecoderAdapter();
		#else
		if (output == null || audioDecoder == null)
			throw UNSUPPORTED;
		#end
	}

	// The image decoder.
	function useImageDecoder():IImageDecoder {
		if (imageDecoder != null)
			return imageDecoder;
		#if js
		imageDecoder = new helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter();
		#elseif cpp
		imageDecoder = new helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter();
		#else
		throw UNSUPPORTED;
		#end
		return imageDecoder;
	}

	// The font rasterizer.
	function useRasterizer():IFontRasterizer {
		if (rasterizer != null)
			return rasterizer;
		#if js
		rasterizer = new helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter();
		#elseif cpp
		rasterizer = new helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter();
		#else
		throw UNSUPPORTED;
		#end
		return rasterizer;
	}

	// The sources the assets are read from: natively the application's directory, and in a page the page's directory, fetched and
	// stored in the application's cache.
	function useSources():Array<AssetSource> {
		if (sources != null)
			return sources;
		#if js
		var http = new helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter();
		var cache = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getCacheDirectory()});
		polled.push(http);
		polled.push(cache);
		sources = [
			new helix.services.assets.ServerSource(system.getApplicationDirectory(), http, new helix.services.assets.RevalidateCache(cache))
		];
		#elseif cpp
		var shipped = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({
			directory: system.getApplicationDirectory(),
			readOnly: true
		});
		polled.push(shipped);
		sources = [new helix.services.assets.FileSystemSource(shipped)];
		#else
		throw UNSUPPORTED;
		#end
		return sources;
	}

	// The file system of the user's data directory, which the saves are written to.
	function useSaveFiles():IFileSystem {
		if (saveFiles != null)
			return saveFiles;
		#if js
		var files = new helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter({name: system.getDataDirectory()});
		#elseif cpp
		var files = new helix.platform.adapters.filesystem.native.NativeFileSystemAdapter({directory: system.getDataDirectory()});
		#else
		var files:IFileSystem = throw UNSUPPORTED;
		#end
		polled.push(files);
		saveFiles = files;
		return saveFiles;
	}
}
