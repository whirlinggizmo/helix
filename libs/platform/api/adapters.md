# helix.platform.adapters

[Back to the library](README.md)

## Sdl3MixerAudioAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/audio/sdl3mixer/Sdl3MixerAudioAdapter.hx`](../src/helix/platform/adapters/audio/sdl3mixer/Sdl3MixerAudioAdapter.hx), `import helix.platform.adapters.audio.sdl3mixer.Sdl3MixerAudioAdapter;`, implements `IAudio`

Provides `IAudio` natively over SDL3_mixer on SDL3's default playback device.

Voices are SDL3_mixer's tracks; a stream is decoded on the main thread at each poll, up to a second ahead, from a file or from a download as it arrives, in its file's channels. A queue is an SDL audio stream its track plays, SDL resampling it. A stream's position is counted from what was decoded and what its track hasn't consumed yet, and it is moved by SDL3_mixer's own decoder seek. A download opens once 16 KiB have arrived (or the whole, when smaller), tried again each time what has arrived doubles while its codec can't open it yet; it is decoded only while 16 KiB ahead of the decoder's reads, or complete, and its voice sounds once a second is decoded. A download that fails plays to where it stopped, then ends. A `Remote` source fails: the caller downloads it, `playsUrls` being false.

```haxe
function new()
var available(get, never):Bool
var running(get, never):Bool
var playsUrls(get, never):Bool
function createClip(samples:haxe.io.Bytes, channelCount:Int):Int
function disposeClip(clip:Int):Void
function openStream(source:StreamSource, opened:Int -> Void, failed:String -> Void):() -> Void
function disposeStream(stream:Int):Void
function getStreamDuration(stream:Int):Float
function getStreamChannelCount(stream:Int):Int
function createQueue(channelCount:Int, sampleRate:Int):Int
function queueSamples(queue:Int, samples:haxe.io.Bytes):Void
function getQueuedFrameCount(queue:Int):Int
function disposeQueue(queue:Int):Void
function playQueue(queue:Int, volume:Float):Int
function playClip(clip:Int, loop:Bool, volume:Float):Int
function playStream(stream:Int, loop:Bool, volume:Float):Int
function stop(voice:Int):Void
function pause(voice:Int, paused:Bool):Void
function setVolume(voice:Int, volume:Float):Bool
function setPitch(voice:Int, pitch:Float):Bool
function setPan(voice:Int, pan:Float):Bool
function isPlaying(voice:Int):Bool
function getPosition(voice:Int):Float
function setPosition(voice:Int, seconds:Float):Bool
function poll():Void
function dispose():Void
```

- `new`: Creates the output, opening the default playback device; without one, clips are still created, audio doesn't play and `available` is false.

## WebAudioAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/audio/webaudio/WebAudioAdapter.hx`](../src/helix/platform/adapters/audio/webaudio/WebAudioAdapter.hx), `import helix.platform.adapters.audio.webaudio.WebAudioAdapter;`, implements `IAudio`

Provides `IAudio` in a browser page, over Web Audio.

Clips are AudioBuffers and streams media elements routed through the audio graph, each voice a source through a gain and a stereo panner, its volume and pan changes approached by setTargetAtTime and its pitch the source's playback rate. A queue's blocks are AudioBuffers scheduled back to back on the context's clock, the browser resampling them; a pitch change reschedules the blocks not yet started. The page's first key, click or tap unlocks audio, as browsers allow it to start only in a user gesture; the page losing focus or being hidden suspends it. A voice requested before then waits, its volume, pitch, pan and pause retained: a clip's or a queue's starts at the first poll once audio runs, and a stream's in the gesture itself, as a phone starts a media element only in one. A stream's voice the browser refuses to play there or later waits again, for the next gesture. A stream retains its media elements, each played once, muted, in the first gesture after it opens, so a phone plays it later without one.

```haxe
function new()
var available(get, never):Bool
var playsUrls(get, never):Bool
var running(get, never):Bool
function createClip(samples:haxe.io.Bytes, channelCount:Int):Int
function getStreamDuration(stream:Int):Float
function getStreamChannelCount(stream:Int):Int
function openStream(source:StreamSource, opened:Int -> Void, failed:String -> Void):() -> Void
function playClip(clip:Int, loop:Bool, volume:Float):Int
function playStream(stream:Int, loop:Bool, volume:Float):Int
function createQueue(channelCount:Int, sampleRate:Int):Int
function queueSamples(queue:Int, samples:haxe.io.Bytes):Void
function getQueuedFrameCount(queue:Int):Int
function disposeQueue(queue:Int):Void
function playQueue(queue:Int, volume:Float):Int
function stop(id:Int):Void
function pause(id:Int, paused:Bool):Void
function setVolume(id:Int, volume:Float):Bool
function setPitch(id:Int, pitch:Float):Bool
function setPan(id:Int, pan:Float):Bool
function isPlaying(id:Int):Bool
function getPosition(id:Int):Float
function setPosition(id:Int, seconds:Float):Bool
function disposeClip(id:Int):Void
function disposeStream(id:Int):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the output, listening for the page's gestures (as they reach the window, before the page's own handlers) and its visibility; an AudioContext doesn't exist until a gesture unlocks audio.
- `poll`: Starts the voices that waited, in the order requested, once audio runs (but for a stream's the browser refused, which wait for a gesture), and releases queue blocks played; media elements and the audio graph run on their own.

## Sdl3MixerAudioDecoderAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/audiodecoder/sdl3mixer/Sdl3MixerAudioDecoderAdapter.hx`](../src/helix/platform/adapters/audiodecoder/sdl3mixer/Sdl3MixerAudioDecoderAdapter.hx), `import helix.platform.adapters.audiodecoder.sdl3mixer.Sdl3MixerAudioDecoderAdapter;`, implements `IAudioDecoder`

Provides `IAudioDecoder` natively over SDL3_mixer's decoder: WAV, Ogg Vorbis, MP3 and FLAC, at the rate requested, resampled by it, in the file's channels (more than 2 mixed down to stereo by SDL), each decode on a worker thread.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, sampleRate:Int, decoded:(samples:haxe.io.Bytes, channelCount:Int) -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder.
- `dispose`: Closes the decoder: a decode still running on its worker finishes, and its result is discarded.

## WebAudioDecoderAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/audiodecoder/webaudio/WebAudioDecoderAdapter.hx`](../src/helix/platform/adapters/audiodecoder/webaudio/WebAudioDecoderAdapter.hx), `import helix.platform.adapters.audiodecoder.webaudio.WebAudioDecoderAdapter;`, implements `IAudioDecoder`

Provides `IAudioDecoder` in a browser page: decodeAudioData on an OfflineAudioContext created at the rate requested, which doesn't require a user gesture and resamples to its rate, in the file's channels; a file of more than 2 is rendered through a stereo OfflineAudioContext, which mixes it down by Web Audio's speaker rules. A rate a context can't accept fails the decode.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, sampleRate:Int, decoded:(samples:haxe.io.Bytes, channelCount:Int) -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder; the page's decoding contexts are created at the first decode at each rate.

## DomClipboardAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/clipboard/dom/DomClipboardAdapter.hx`](../src/helix/platform/adapters/clipboard/dom/DomClipboardAdapter.hx), `import helix.platform.adapters.clipboard.dom.DomClipboardAdapter;`, implements `IClipboard`

Provides `IClipboard` in a browser page, over the Clipboard API (`navigator.clipboard`): text, and an image as `image/png`.

The browser may request the player's permission before a read, and allows the page to write only while it has the keyboard, soon after a press. A page served without HTTPS (other than from localhost) doesn't have a clipboard, so every call fails, at the next `DomEventsAdapter` poll. Chromium re-encodes an image it places on the clipboard, so one read back is the same picture in another PNG.

```haxe
function new()
function requestText(read:String -> Void, ?failed:String -> Void):Bool
function setText(text:String, ?done:() -> Void, ?failed:String -> Void):Void
function requestImage(read:haxe.io.Bytes -> Void, ?failed:String -> Void):Bool
function setImage(png:haxe.io.Bytes, ?done:() -> Void, ?failed:String -> Void):Void
function dispose():Void
```

- `new`: Uses the page's clipboard.

## Sdl3ClipboardAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/clipboard/sdl3/Sdl3ClipboardAdapter.hx`](../src/helix/platform/adapters/clipboard/sdl3/Sdl3ClipboardAdapter.hx), `import helix.platform.adapters.clipboard.sdl3.Sdl3ClipboardAdapter;`, implements `IClipboard`

Provides `IClipboard` on SDL3, natively: the system's clipboard, its text and an image as `image/png`. SDL reads and writes during the call, and the result arrives at the next `Sdl3EventsAdapter` poll. It is created after the window, as SDL's clipboard requires its video.

```haxe
function new()
function requestText(read:String -> Void, ?failed:String -> Void):Bool
function setText(text:String, ?done:() -> Void, ?failed:String -> Void):Void
function requestImage(read:haxe.io.Bytes -> Void, ?failed:String -> Void):Bool
function setImage(png:haxe.io.Bytes, ?done:() -> Void, ?failed:String -> Void):Void
function dispose():Void
```

- `new`: Uses SDL's clipboard.

## DomEventsAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/events/dom/DomEventsAdapter.hx`](../src/helix/platform/adapters/events/dom/DomEventsAdapter.hx), `import helix.platform.adapters.events.dom.DomEventsAdapter;`, implements `IEvents`

Provides `IEvents` in a browser page.

It listens to the page's focus and visibility, the viewport's size, which the canvas follows, a lost WebGL context and files dropped on the canvas, and for the player's first press anywhere in the page, until it arrives. Each listener only records; `poll` delivers what was recorded since the last one, after which the window's requests complete, and the mouse's and the clipboard's whose result was known at once. The device adapters built over it (`DomKeyboardAdapter`, `DomMouseAdapter`, `DomTouchAdapter`, `DomGamepadsAdapter`, `DomTiltAdapter`) add their events to the same records.

```haxe
function new(options:DomEventsAdapterOptions)
function poll():Void
var unlocked(get, never):Bool
var events(get, never):Array<Event>
function wait(timeout:Float):Void
function dispose():Void
```

- `new`: Starts listening to the page and the canvas the application draws in.
  - `options`: The canvas's id.
  - throws `String`: The page doesn't have a canvas with that id.

## DomEventsAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/events/dom/DomEventsAdapterOptions.hx`](../src/helix/platform/adapters/events/dom/DomEventsAdapterOptions.hx), `import helix.platform.adapters.events.dom.DomEventsAdapterOptions;`

Represents what `DomEventsAdapter` listens to.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String}
```

```haxe
final canvasId:String
```

- `canvasId`: Gets the id of the canvas the application draws in: where the pointer is read and what the WebGL context belongs to.

## Sdl3EventsAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/events/sdl3/Sdl3EventsAdapter.hx`](../src/helix/platform/adapters/events/sdl3/Sdl3EventsAdapter.hx), `import helix.platform.adapters.events.sdl3.Sdl3EventsAdapter;`, implements `IEvents`

Provides `IEvents` on SDL3, natively: its one queue drained at each poll, after which the window's requests, the mouse's lock and the clipboard's requests complete.

The window must be open (`Sdl3WindowAdapter`) before the first poll. SDL's events for a device are disabled until its adapter is constructed over this one (`Sdl3KeyboardAdapter`, `Sdl3MouseAdapter`, `Sdl3TouchAdapter`, `Sdl3GamepadsAdapter`), except a key, a mouse button and a finger lifting, which stay enabled until the first press has arrived.

```haxe
function new()
var unlocked(get, never):Bool
function poll():Void
var events(get, never):Array<Event>
function wait(timeout:Float):Void
function dispose():Void
```

- `new`: Sets up SDL's events, with each device's events not yet requested.

## DownloadExportAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/export/download/DownloadExportAdapter.hx`](../src/helix/platform/adapters/export/download/DownloadExportAdapter.hx), `import helix.platform.adapters.export.download.DownloadExportAdapter;`, implements `IExport`

Provides `IExport` in a page: the file is downloaded, as a link with the download attribute does it; the browser may request where, or store it in its downloads.

The page can't know whether the user saved it: `exported` reports only that the download began.

```haxe
function new()
function export(name:String, mimeType:String, bytes:haxe.io.Bytes, exported:(where:String) -> Void, failed:String -> Void):Void
```

- `new`: Creates the adapter, downloading through the page's document.

## FileSystemExportAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/export/filesystem/FileSystemExportAdapter.hx`](../src/helix/platform/adapters/export/filesystem/FileSystemExportAdapter.hx), `import helix.platform.adapters.export.filesystem.FileSystemExportAdapter;`, implements `IExport`

Provides `IExport` natively: the file is written into a directory, created when first required, whole or not at all (`AtomicFile`).

```haxe
function new(options:FileSystemExportAdapterOptions)
function export(name:String, mimeType:String, bytes:haxe.io.Bytes, exported:(where:String) -> Void, failed:String -> Void):Void
```

- `new`: Creates the adapter.
  - `options`: The directory files go to.

## FileSystemExportAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/export/filesystem/FileSystemExportAdapterOptions.hx`](../src/helix/platform/adapters/export/filesystem/FileSystemExportAdapterOptions.hx), `import helix.platform.adapters.export.filesystem.FileSystemExportAdapterOptions;`

Represents where `FileSystemExportAdapter` writes.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{directory:String}
```

```haxe
final directory:String
```

- `directory`: Gets the directory files go to, created when first required.

## BrowserFileSystemAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapter.hx`](../src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapter.hx), `import helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter;`, implements `IFileSystem`

Provides `IFileSystem` in a page: Files in an IndexedDB database, each a Blob keyed by its path that stores when it was written, and a located file a Blob's URL, released by revoking it.

A directory is the paths that start with its name and a `/`. Operations requested before the database opens wait for it.

```haxe
function new(options:BrowserFileSystemAdapterOptions)
var root(get, never):String
var canWrite(get, never):Bool
function read(path:String, maxBytes:Int, loaded:haxe.io.Bytes -> Void, missing:() -> Void, failed:String -> Void):() -> Void
function write(path:String, bytes:haxe.io.Bytes, written:() -> Void, failed:String -> Void):Void
function deleteFile(path:String, deleted:() -> Void, failed:String -> Void):Void
function deleteFiles(deleted:() -> Void, failed:String -> Void):Void
function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:() -> Void, failed:String -> Void):Void
function list(directory:String, listed:Array<String> -> Void, missing:() -> Void, failed:String -> Void):Void
function locate(path:String, located:(location:String, release:() -> Void) -> Void, missing:() -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Opens an IndexedDB database, creating it if required; operations fail if it can't open.
  - `options`: The database's name.
- `poll`: Doesn't do anything: IndexedDB's callbacks already execute on the main thread.

## BrowserFileSystemAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapterOptions.hx`](../src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapterOptions.hx), `import helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapterOptions;`

Represents the database `BrowserFileSystemAdapter` opens.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{name:String}
```

```haxe
final name:String
```

- `name`: Gets the IndexedDB database's name.

## NativeFileSystemAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapter.hx`](../src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapter.hx), `import helix.platform.adapters.filesystem.native.NativeFileSystemAdapter;`, implements `IFileSystem`

Provides `IFileSystem` natively: files under a directory on disk, each operation on a worker thread.

A write is whole or not at all (`AtomicFile`), so a reader never observes half a file. A located file is its path, and doesn't require a release. A file's information is its stat: its size, and its modification time to the second or finer, as the OS stores it.

```haxe
function new(options:NativeFileSystemAdapterOptions)
var root(get, never):String
var canWrite(get, never):Bool
function read(path:String, maxBytes:Int, loaded:haxe.io.Bytes -> Void, missing:() -> Void, failed:String -> Void):() -> Void
function write(path:String, bytes:haxe.io.Bytes, written:() -> Void, failed:String -> Void):Void
function deleteFile(path:String, deleted:() -> Void, failed:String -> Void):Void
function deleteFiles(deleted:() -> Void, failed:String -> Void):Void
function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:() -> Void, failed:String -> Void):Void
function list(path:String, listed:Array<String> -> Void, missing:() -> Void, failed:String -> Void):Void
function locate(path:String, located:(location:String, release:() -> Void) -> Void, missing:() -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates a file system over a directory, created when first written.
  - `options`: The directory, and whether it is read-only.
- `dispose`: Doesn't do anything to close: a worker still running finishes on its own, and its result is discarded.

## NativeFileSystemAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapterOptions.hx`](../src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapterOptions.hx), `import helix.platform.adapters.filesystem.native.NativeFileSystemAdapterOptions;`

Represents the directory `NativeFileSystemAdapter` stores files in, and how.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{directory:String, ?readOnly:Bool}
```

```haxe
final directory:String
final readOnly:Bool = false
```

- `directory`: Gets the directory, created when first written.
- `readOnly`: Gets a value indicating whether writing, removing and clearing are refused, as for the files an application ships with; false by default.

## CanvasFontRasterizerAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/fontrasterizer/canvas/CanvasFontRasterizerAdapter.hx`](../src/helix/platform/adapters/fontrasterizer/canvas/CanvasFontRasterizerAdapter.hx), `import helix.platform.adapters.fontrasterizer.canvas.CanvasFontRasterizerAdapter;`, implements `IFontRasterizer`

Provides `IFontRasterizer` in a page: the font loaded as a `FontFace` and its glyphs drawn with `fillText` on an `OffscreenCanvas`.

What stb_truetype reads from the font's tables is read here the same way (helix-formats' `TrueTypeTables`): the metrics, which glyphs it has, the advances, and a TrueType glyph's box, so glyphs are placed and sized as natively. The pixels are the browser's: coverage may differ by a level or so at a glyph's edges, and an OpenType glyph with CFF outlines is boxed by what the canvas measures. Signed distances are computed from the glyph drawn 8 times larger, by a distance transform, within about a sixteenth of a pixel of stb_truetype's.

```haxe
function new()
function rasterize(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function rasterizeDistanceField(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function openFont(encoded:haxe.io.Bytes, opened:(font:Int) -> Void, failed:String -> Void):Void
function rasterizeOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function rasterizeDistanceFieldOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function closeFont(font:Int):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the rasterizer.
- `poll`: Doesn't do anything: the page's promises already resolve on the main thread.
- `dispose`: Closes the rasterizer and every font it opened.

## StbFontRasterizerAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/fontrasterizer/stb/StbFontRasterizerAdapter.hx`](../src/helix/platform/adapters/fontrasterizer/stb/StbFontRasterizerAdapter.hx), `import helix.platform.adapters.fontrasterizer.stb.StbFontRasterizerAdapter;`, implements `IFontRasterizer`

Provides `IFontRasterizer` natively over stb_truetype, each rasterize on a worker thread.

stb_truetype doesn't check what it reads, so the font's tables are first read by helix-formats' `TrueTypeTables`, as the canvas adapter reads them: bytes that aren't a font, or a font whose tables lie outside its bytes, fail with the same message.

```haxe
function new()
function rasterize(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function rasterizeDistanceField(encoded:haxe.io.Bytes, size:Float, codepoints:Array<Int>, rasterized:(glyphs:Array<RasterGlyph>, ascent:Float, descent:Float, lineGap:Float) -> Void, failed:String -> Void):Void
function openFont(encoded:haxe.io.Bytes, opened:(font:Int) -> Void, failed:String -> Void):Void
function rasterizeOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function rasterizeDistanceFieldOpened(font:Int, size:Float, codepoints:Array<Int>):RasterFont
function closeFont(font:Int):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the rasterizer.
- `dispose`: Closes the rasterizer and every font it opened: a rasterize still running on its worker finishes, and its result is discarded.

## DomGamepadsAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapter.hx`](../src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapter.hx), `import helix.platform.adapters.gamepads.dom.DomGamepadsAdapter;`, implements `IGamepads`

Provides `IGamepads` in a browser page, read at each `IEvents.poll` in the W3C standard layout.

A page detects a gamepad only after a button press on it. The Gamepad API doesn't have button events, so a change between two polls is one.

```haxe
function new(options:DomGamepadsAdapterOptions)
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Starts reading the gamepads at each poll.
  - `options`: The events adapter whose poll reads them.

## DomGamepadsAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapterOptions.hx`](../src/helix/platform/adapters/gamepads/dom/DomGamepadsAdapterOptions.hx), `import helix.platform.adapters.gamepads.dom.DomGamepadsAdapterOptions;`

Represents what `DomGamepadsAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3GamepadsAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapter.hx`](../src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapter.hx), `import helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapter;`, implements `IGamepads`

Provides `IGamepads` on SDL3, natively, through SDL's controller database, in the W3C standard layout.

SDL's gamepad subsystem starts with it and stops at `dispose`. Gamepads are read whether the window has the keyboard or not.

```haxe
function new(options:Sdl3GamepadsAdapterOptions)
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Starts SDL's gamepads.
  - `options`: The events adapter its events are delivered by.

## Sdl3GamepadsAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapterOptions.hx`](../src/helix/platform/adapters/gamepads/sdl3/Sdl3GamepadsAdapterOptions.hx), `import helix.platform.adapters.gamepads.sdl3.Sdl3GamepadsAdapterOptions;`

Represents what `Sdl3GamepadsAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3GpuGraphicsAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/graphics/sdl3gpu/Sdl3GpuGraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/sdl3gpu/Sdl3GpuGraphicsAdapter.hx), `import helix.platform.adapters.graphics.sdl3gpu.Sdl3GpuGraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on SDL_GPU, natively: Vulkan, Direct3D 12 or Metal.

SDL selects the graphics API for the system; the environment variable SDL_GPU_DRIVER chooses another. Programs originate from a `ShaderSource`'s SDL_GPU stages (`ShaderSource.sdlGpu`).

```haxe
function new()
function createShader(source:ShaderSource):Int
function dispose():Void
```

- `new`: Creates the GPU device and claims the window, which must already exist.
  - throws `String`: SDL cannot create the device or claim the window.

## SokolGraphicsAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/graphics/sokol/SokolGraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/sokol/SokolGraphicsAdapter.hx), `import helix.platform.adapters.graphics.sokol.SokolGraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on sokol_gfx, natively, drawing with GL 4.1 in the window's context.

Programs originate from a `ShaderSource`'s GLSL 410, each uniform block a uniform of its struct type there, whose members the adapter sets by their types from the reflection (sokol_gfx's own uniform layout can't contain a struct's padding).

```haxe
function new()
function createShader(source:ShaderSource):Int
function dispose():Void
```

- `new`: Creates the adapter, setting up sokol_gfx in the window's GL context, which must already exist.

## WebGl2GraphicsAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapter.hx`](../src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapter.hx), `import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapter;`, implements `IGraphics`

Provides `IGraphics` on a canvas's WebGL2 context.

It builds programs from a `ShaderSource`'s GLSL ES 300 and pipelines from a `PipelineDesc`. A lost context (`Event.GraphicsLost`) is handled as `IGraphics` specifies: every call is ignored until the browser restores the context, when the adapter recreates programs, stream buffers, data textures, render targets and shadow maps under their handles from the descriptions it received, and discards textures and static buffers.

A draw sets only the GL state that differs from the last draw's. A layout over static buffers is stored as a vertex array object, bound again when the same mesh is drawn, and each draw's uniform blocks are written to buffers of their own, used in turn over three frames, so a write never waits on a draw still reading.

```haxe
function new(options:WebGl2GraphicsAdapterOptions)
var msaaSampleCount(get, never):Int
var maxMsaaSampleCount(get, never):Int
var device(get, never):GraphicsDevice
function createTexture(width:Int, height:Int, levels:Array<haxe.io.Bytes>, ?format:TextureFormat = Rgba8):Int
function createTextureFromImage(image:IDecodedImage):Int
function createDataTexture(width:Int, height:Int):Int
function updateTexture(handle:Int, x:Int, y:Int, width:Int, height:Int, data:haxe.io.Bytes):Void
function createCubeTexture(size:Int, levels:Array<haxe.io.Bytes>, format:TextureFormat):Int
function canSample(format:TextureFormat):Bool
function createBuffer(capacityBytes:Int):Int
function createStaticBuffer(data:haxe.io.Bytes, bytes:Int, index:Bool):Int
function updateBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Void
function appendBuffer(handle:Int, data:haxe.io.Bytes, usedBytes:Int):Int
function createShader(source:ShaderSource):Int
function disposeShader(handle:Int):Void
function createPipeline(desc:PipelineDesc):Int
function disposePipeline(handle:Int):Void
function canRender(format:TextureFormat):Bool
var textureBytes(get, never):Float
var bufferBytes(get, never):Float
function getMaxRenderTargetMsaaSampleCount(format:TextureFormat):Int
function createRenderTarget(width:Int, height:Int, ?format:TextureFormat = Rgba8, ?depth:RenderTargetDepth = Buffer, ?msaaSampleCount:Int = 0, ?bottomRowFirst:Bool = false):Int
function getRenderTargetDepth(target:Int):Int
function createShadowMap(size:Int, layerCount:Int):Int
function beginShadowPass(map:Int, layerIndex:Int):Void
function beginTargetPass(target:Int, red:Float, green:Float, blue:Float, alpha:Float):Void
function resumeTargetPass(target:Int):Void
function endTargetPass():Void
function beginFrame(width:Int, height:Int, clearColor:Int):Void
function applyScissor(x:Int, y:Int, w:Int, h:Int):Void
function resetScissor():Void
function applyViewport(x:Int, y:Int, w:Int, h:Int):Void
function draw(pipeline:Int, buffers:Array<Int>, bufferOffsets:Null<Array<Int>>, indexBuffer:Int, firstElementIndex:Int, elementCount:Int, firstInstanceIndex:Int, instanceCount:Int, textures:Array<Int>, samplings:Array<Sampling>, uniforms:Array<Null<haxe.io.Bytes>>):Void
function endFrame():Void
function present():Void
function readPixels(handle:Int, read:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function disposeBuffer(handle:Int):Void
function disposeTexture(handle:Int):Void
function dispose():Void
```

- `new`: Creates the adapter on a canvas's WebGL2 context.
  - `options`: The canvas's id, its samples, whether its drawing buffer is preserved and whether it is transparent.
  - throws `String`: The page doesn't have a canvas with that id.
  - throws `GraphicsUnavailableException`: The browser doesn't have WebGL2.

  The context has a depth buffer without a stencil, and alpha only when transparent, its colors not premultiplied. When antialiased, the browser chooses the number of samples, nearly always 4.

## WebGl2GraphicsAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapterOptions.hx`](../src/helix/platform/adapters/graphics/webgl2/WebGl2GraphicsAdapterOptions.hx), `import helix.platform.adapters.graphics.webgl2.WebGl2GraphicsAdapterOptions;`

Represents how `WebGl2GraphicsAdapter` creates its context.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String, ?msaaSampleCount:Int, ?preserveDrawingBuffer:Bool, ?transparent:Bool}
```

```haxe
final canvasId:String
final msaaSampleCount:Int = 1
final preserveDrawingBuffer:Bool = false
final transparent:Bool = false
```

- `canvasId`: Gets the id of the canvas whose WebGL2 context is drawn with.
- `msaaSampleCount`: Gets the number of multisampling samples a pixel requests; 1, the default, without multisampling. A count over 1 creates an antialiased context, and the browser chooses the number, nearly always 4.
- `preserveDrawingBuffer`: Gets a value indicating whether the drawing buffer is preserved after a frame is presented, so it can be read back later; false by default.
- `transparent`: Gets whether the canvas is see-through where alpha remains below 1 after drawing, displaying the page under it; false by default, the canvas opaque. Its colors aren't premultiplied by their alpha.

## FetchApiHttpAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/http/fetchapi/FetchApiHttpAdapter.hx`](../src/helix/platform/adapters/http/fetchapi/FetchApiHttpAdapter.hx), `import helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter;`, implements `IHttp`

Provides `IHttp` in a page over `fetch`: the body read as it arrives, aborted through an `AbortController`.

Conditional headers (`If-None-Match`, `If-Modified-Since`) to another origin would require a CORS preflight the server may refuse, so there they are omitted and the browser revalidates its own copy instead (cache `no-cache`), returning 200.

A body cut short of its `Content-Length` fails. Browsers fail most of those themselves, but not all: Chromium treats a connection closed partway through the head as a whole head and an empty body, and Firefox a compressed body cut short as a whole one. So a body that ends is checked against its `Content-Length`: by the bytes the browser's Resource Timing entry for the request reports as arrived, where the entry can be read (from the page's origin, or a server that sends `Timing-Allow-Origin`); or else by the bytes read, where the response is from the page's origin and isn't compressed. Where both checks are unavailable, a response from another origin without `Timing-Allow-Origin`, `done` is called unchecked. A 204 or 304 response doesn't have a body to check. A status below 100, which Chromium produces from a status line cut short, fails without `head`.

A browser opens at most six connections to a server over HTTP/1.1 and queues the requests past them, so a request behind six others of this adapter's to the same origin isn't timed until one of them ends; the page's other requests aren't counted.

The page's Resource Timing buffer is raised whenever it becomes full, so each request's entry is retained, until `dispose`.

```haxe
function new()
function get(url:String, noCache:Bool, headers:Map<String, String>, head:(status:Int, headers:Map<String, String>) -> Void, body:haxe.io.Bytes -> Void, done:() -> Void, failed:String -> Void, ?idleTimeout:Float):() -> Void
function poll():Void
function dispose():Void
```

- `new`: Creates the adapter.
- `poll`: Doesn't do anything: the page's callbacks already execute on the main thread.

## HaxeHttpAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/http/haxehttp/HaxeHttpAdapter.hx`](../src/helix/platform/adapters/http/haxehttp/HaxeHttpAdapter.hx), `import helix.platform.adapters.http.haxehttp.HaxeHttpAdapter;`, implements `IHttp`

Provides `IHttp` natively over `sys.Http`, on a worker thread for each transfer.

It fetches http and https URLs only, failing others; `noCache` doesn't have a cache to bypass; an abort stops a transfer at its next part of the body, not while it connects. The idle timeout applies to each wait on the connection: its connect, each read and each write. Looking up the server's name isn't timed; the system's resolver times out on its own.

```haxe
function new()
function get(url:String, noCache:Bool, headers:Map<String, String>, head:(status:Int, headers:Map<String, String>) -> Void, body:haxe.io.Bytes -> Void, done:() -> Void, failed:String -> Void, ?idleTimeout:Float):() -> Void
function poll():Void
function dispose():Void
```

- `new`: Creates the adapter.

## CanvasImageDecoderAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/imagedecoder/canvas/CanvasImageDecoderAdapter.hx`](../src/helix/platform/adapters/imagedecoder/canvas/CanvasImageDecoderAdapter.hx), `import helix.platform.adapters.imagedecoder.canvas.CanvasImageDecoderAdapter;`, implements `IImageDecoder`

Provides `IImageDecoder` in a page over its own decoder (`createImageBitmap`, without color conversion or premultiplying).

`decodeForGpu` returns the bitmap itself, which the graphics adapter uploads as it is. `decode` reads it back through an `OffscreenCanvas`, which stores pixels premultiplied, so a partly transparent pixel may be read back a level or two off the file's value.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, decoded:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder.
- `poll`: Doesn't do anything: the page's promises already resolve on the main thread.

## StbImageDecoderAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/imagedecoder/stb/StbImageDecoderAdapter.hx`](../src/helix/platform/adapters/imagedecoder/stb/StbImageDecoderAdapter.hx), `import helix.platform.adapters.imagedecoder.stb.StbImageDecoderAdapter;`, implements `IImageDecoder`

Provides `IImageDecoder` natively over stb_image, each decode on a worker thread.

```haxe
function new()
function decode(encoded:haxe.io.Bytes, decoded:(pixels:haxe.io.Bytes, width:Int, height:Int) -> Void, failed:String -> Void):Void
function decodeForGpu(encoded:haxe.io.Bytes, decoded:IDecodedImage -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the decoder.
- `dispose`: Closes the decoder: a decode still running on its worker finishes, and its result is discarded.

## DomKeyboardAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapter.hx`](../src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapter.hx), `import helix.platform.adapters.keyboard.dom.DomKeyboardAdapter;`, implements `IKeyboard`

Provides `IKeyboard` in a browser page: keys and typed text from the window.

A key still down when the page loses the keyboard arrives as a `KeyUp` just before `FocusLost`, as a page doesn't receive a keyup for a key released while it hasn't the keyboard. The page retains its own shortcuts (with Ctrl, Meta or Alt) and the function keys; the application receives the rest.

```haxe
function new(options:DomKeyboardAdapterOptions)
var textInput(get, set):Bool
function dispose():Void
```

- `new`: Starts listening to the keyboard.
  - `options`: The events adapter its events are delivered by.
- `textInput`: Gets or sets whether typed text arrives. A computer's keys type while it is on; a phone doesn't display a keyboard, which requires a focused input element.

## DomKeyboardAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapterOptions.hx`](../src/helix/platform/adapters/keyboard/dom/DomKeyboardAdapterOptions.hx), `import helix.platform.adapters.keyboard.dom.DomKeyboardAdapterOptions;`

Represents what `DomKeyboardAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3KeyboardAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapter.hx`](../src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapter.hx), `import helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapter;`, implements `IKeyboard`

Provides `IKeyboard` on SDL3, natively: keys by their physical position, and typed text through SDL's text input.

SDL releases each key still down as the window loses the keyboard, so its `KeyUp` arrives.

```haxe
function new(options:Sdl3KeyboardAdapterOptions)
var textInput(get, set):Bool
function dispose():Void
```

- `new`: Enables SDL's keyboard events.
  - `options`: The events adapter its events are delivered by.
- `textInput`: Gets or sets whether typed text arrives. While it is on, SDL's text input is started on the window: a phone displays its keyboard, and Windows with a gamepad plugged in may display its touch keyboard.

## Sdl3KeyboardAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapterOptions.hx`](../src/helix/platform/adapters/keyboard/sdl3/Sdl3KeyboardAdapterOptions.hx), `import helix.platform.adapters.keyboard.sdl3.Sdl3KeyboardAdapterOptions;`

Represents what `Sdl3KeyboardAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## DomMouseAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/mouse/dom/DomMouseAdapter.hx`](../src/helix/platform/adapters/mouse/dom/DomMouseAdapter.hx), `import helix.platform.adapters.mouse.dom.DomMouseAdapter;`, implements `IMouse`

Provides `IMouse` in a browser page: the mouse's and a pen's buttons, moves and wheel over the canvas, in its framebuffer pixels.

The canvas retains a pressed mouse until it is released, so a drag out of it still arrives. Its context menu is prevented from displaying. The cursor is the canvas's CSS cursor, and the lock is the browser's pointer lock on the canvas.

```haxe
function new(options:DomMouseAdapterOptions)
var cursorVisible(get, set):Bool
var cursorShape(get, set):CursorShape
var locked(get, never):Bool
function requestLock(locked:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function canSetPosition():Bool
function setPosition(x:Float, y:Float):Bool
function dispose():Void
```

- `new`: Starts listening to the mouse over the canvas.
  - `options`: The events adapter its events are delivered by.

## DomMouseAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/mouse/dom/DomMouseAdapterOptions.hx`](../src/helix/platform/adapters/mouse/dom/DomMouseAdapterOptions.hx), `import helix.platform.adapters.mouse.dom.DomMouseAdapterOptions;`

Represents what `DomMouseAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3MouseAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapter.hx`](../src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapter.hx), `import helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapter;`, implements `IMouse`

Provides `IMouse` on SDL3, natively: the mouse's and a pen's buttons, moves and wheel over the window, in framebuffer pixels. SDL's mouse generated from a touch is passed over. The cursor is SDL's system cursor of each shape, and the lock is SDL's relative mouse mode, resolved at the next `Sdl3EventsAdapter` poll.

```haxe
function new(options:Sdl3MouseAdapterOptions)
var cursorVisible(get, set):Bool
var cursorShape(get, set):CursorShape
var locked(get, never):Bool
function requestLock(locked:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function canSetPosition():Bool
function setPosition(x:Float, y:Float):Bool
function dispose():Void
```

- `new`: Enables SDL's mouse events.
  - `options`: The events adapter its events are delivered by.

## Sdl3MouseAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapterOptions.hx`](../src/helix/platform/adapters/mouse/sdl3/Sdl3MouseAdapterOptions.hx), `import helix.platform.adapters.mouse.sdl3.Sdl3MouseAdapterOptions;`

Represents what `Sdl3MouseAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## DomSystemAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/system/dom/DomSystemAdapter.hx`](../src/helix/platform/adapters/system/dom/DomSystemAdapter.hx), `import helix.platform.adapters.system.dom.DomSystemAdapter;`, implements `ISystem`

Provides `ISystem` in a browser page: the device as the browser describes it, and options from the URL's query.

The system originates from the user agent (an iPad's from its touch points), a fine pointer from the any-pointer media query.

```haxe
function new()
var company(default, null):String
var product(default, null):String
var device(get, never):Device
function getOption(name:String):Null<String>
function getTime():Float
function getMemoryBytes():Float
function getApplicationDirectory():String
function getDataDirectory():String
function openUrl(url:String):Bool
function getCacheDirectory():String
```

- `new`: Creates the system's facts for the application the `helix-company` and `helix-product` defines name.

## Sdl3SystemAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/system/sdl3/Sdl3SystemAdapter.hx`](../src/helix/platform/adapters/system/sdl3/Sdl3SystemAdapter.hx), `import helix.platform.adapters.system.sdl3.Sdl3SystemAdapter;`, implements `ISystem`

Provides `ISystem` on SDL3, natively: the platform SDL names, options from HELIX_ environment variables, SDL's monotonic clock, the application's directory as SDL locates it, and the OS's directories by each OS's rules.

A mouse is assumed. The directories follow the rules SDL's `SDL_GetPrefPath` does for data, without its creating the directory, and the same OS conventions for the cache, which SDL doesn't have a call for. Each originates from its environment variable when that's set, and from the OS when it isn't (the user database's home directory, Windows' shell folders); an empty one counts as unset. A variable set to a path that isn't absolute throws, naming it, where the XDG specification would ignore it: someone set it, and quietly writing elsewhere would hide the mistake.

```haxe
function new()
var company(default, null):String
var product(default, null):String
var device(get, never):Device
function getOption(name:String):Null<String>
function getTime():Float
function getMemoryBytes():Float
function getApplicationDirectory():String
function getDataDirectory():String
function openUrl(url:String):Bool
function getCacheDirectory():String
```

- `new`: Creates the system's facts for the application the `helix-company` and `helix-product` defines name.

## DomTiltAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/tilt/dom/DomTiltAdapter.hx`](../src/helix/platform/adapters/tilt/dom/DomTiltAdapter.hx), `import helix.platform.adapters.tilt.dom.DomTiltAdapter;`, implements `ITilt`

Provides `ITilt` in a browser page: the device's orientation (deviceorientation), requested at the next tap where the browser requires permission (iOS, and Chrome on Android).

```haxe
function new(options:DomTiltAdapterOptions)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
function dispose():Void
```

- `new`: Creates the tilt, off until `requestAccess`.
  - `options`: The events adapter its events are delivered by.
- `requestAccess`: Requests the device's orientation.
  Where the browser requests permission (iOS, and Chrome on Android), permission is requested at the next tap, which displays the browser's prompt. A page that isn't secure doesn't receive any readings (NeedsHttps). Once the browser doesn't require permission, or has granted it, the status is Starting until the first reading. A second and a half without a reading, counted from when the page has its focus, is reported unavailable without calling `failed`, and the adapter continues listening, as a phone's sensor may start late.
- `releaseAccess`: Stops the readings and any request still waiting for a tap.

## DomTiltAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/tilt/dom/DomTiltAdapterOptions.hx`](../src/helix/platform/adapters/tilt/dom/DomTiltAdapterOptions.hx), `import helix.platform.adapters.tilt.dom.DomTiltAdapterOptions;`

Represents what `DomTiltAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3TiltAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapter.hx`](../src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapter.hx), `import helix.platform.adapters.tilt.sdl3.Sdl3TiltAdapter;`, implements `ITilt`

Provides `ITilt` on SDL3, natively. Motion sensors aren't read yet, so the tilt is unavailable on every target.

```haxe
function new(options:Sdl3TiltAdapterOptions)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
function dispose():Void
```

- `new`: Creates the tilt.
  - `options`: The events adapter its events are delivered by.
- `requestAccess`: Returns false, without calling either callback, and reports `Unavailable` at the next poll: motion sensors aren't read.
- `releaseAccess`: Doesn't do anything: sensors aren't read.
- `dispose`: Doesn't do anything: sensors aren't read.

## Sdl3TiltAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapterOptions.hx`](../src/helix/platform/adapters/tilt/sdl3/Sdl3TiltAdapterOptions.hx), `import helix.platform.adapters.tilt.sdl3.Sdl3TiltAdapterOptions;`

Represents what `Sdl3TiltAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## DomTouchAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/touch/dom/DomTouchAdapter.hx`](../src/helix/platform/adapters/touch/dom/DomTouchAdapter.hx), `import helix.platform.adapters.touch.dom.DomTouchAdapter;`, implements `ITouch`

Provides `ITouch` in a browser page: fingers on the canvas, in its framebuffer pixels.

The canvas retains a finger until it lifts, so one sliding off it still arrives. While it exists the canvas's `touch-action` is `none`, so the browser doesn't use a moving finger to scroll or zoom the page, which would cancel it; one the browser uses anyway arrives as its `TouchUp`. A landing finger receives the smallest id not used by any finger down, as natively.

```haxe
function new(options:DomTouchAdapterOptions)
var available(get, never):Bool
function dispose():Void
```

- `new`: Starts listening to fingers on the canvas.
  - `options`: The events adapter its events are delivered by.

## DomTouchAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/touch/dom/DomTouchAdapterOptions.hx`](../src/helix/platform/adapters/touch/dom/DomTouchAdapterOptions.hx), `import helix.platform.adapters.touch.dom.DomTouchAdapterOptions;`

Represents what `DomTouchAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:DomEventsAdapter}
```

```haxe
final events:DomEventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## Sdl3TouchAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapter.hx`](../src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapter.hx), `import helix.platform.adapters.touch.sdl3.Sdl3TouchAdapter;`, implements `ITouch`

Provides `ITouch` on SDL3, natively: fingers on the window, in framebuffer pixels, each numbered by its place among the fingers down. A touch SDL cancels arrives as its `TouchUp`.

```haxe
function new(options:Sdl3TouchAdapterOptions)
var available(get, never):Bool
function dispose():Void
```

- `new`: Enables SDL's finger events.
  - `options`: The events adapter its events are delivered by.

## Sdl3TouchAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapterOptions.hx`](../src/helix/platform/adapters/touch/sdl3/Sdl3TouchAdapterOptions.hx), `import helix.platform.adapters.touch.sdl3.Sdl3TouchAdapterOptions;`

Represents what `Sdl3TouchAdapter` is built over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{events:Sdl3EventsAdapter}
```

```haxe
final events:Sdl3EventsAdapter
```

- `events`: Gets the events adapter whose `poll` delivers its events.

## DomWindowAdapter

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/window/dom/DomWindowAdapter.hx`](../src/helix/platform/adapters/window/dom/DomWindowAdapter.hx), `import helix.platform.adapters.window.dom.DomWindowAdapter;`, implements `IWindow`

Provides `IWindow` in a browser page: the page is the window.

Its title is the document's, its size the canvas's box on the page (the viewport's where the page doesn't size it), and fullscreen and visibility are the canvas's, whose drawing buffer follows that box at the ratio the options choose: the canvas's logical size until `highDpi` is set, then the device's pixel ratio times it. A page can't move, size, maximize or minimize its window, choose a display, or close; it detects one display, the screen. Those requests fail at the next `DomEventsAdapter` poll, stating so, and what a page can do completes there too; fullscreen and the orientation complete as the browser does. A dropped file is the File the canvas's drop delivered, read later.

```haxe
function new(options:DomWindowAdapterOptions)
var framebufferWidth(get, never):Int
var framebufferHeight(get, never):Int
var pixelRatio(get, never):Float
var focused(get, never):Bool
var title(get, set):String
var width(get, never):Int
var height(get, never):Int
var safeAreaX(get, never):Int
var safeAreaY(get, never):Int
var safeAreaWidth(get, never):Int
var safeAreaHeight(get, never):Int
function requestSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function canMove():Bool
var x(get, never):Int
var y(get, never):Int
function requestPosition(x:Int, y:Int, ?done:() -> Void, ?failed:String -> Void):Bool
var orientation(get, never):Orientation
function requestOrientation(orientation:Orientation, ?done:() -> Void, ?failed:String -> Void):Bool
function canFullscreen():Bool
var fullscreen(get, never):Bool
function requestFullscreen(enabled:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var maximized(get, never):Bool
function requestMaximized(maximized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var minimized(get, never):Bool
function requestMinimized(minimized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function requestFocus(?done:() -> Void, ?failed:String -> Void):Bool
function setIcon(width:Int, height:Int, pixels:haxe.io.Bytes):Void
var opacity(get, never):Float
function requestOpacity(opacity:Float, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMinimumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMaximumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function getDisplayRefreshRate(displayIndex:Int):Float
var visible(get, never):Bool
function requestVisible(visible:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var vsync(get, set):Bool
var displayCount(get, never):Int
var displayIndex(get, never):Int
function requestDisplayIndex(displayIndex:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function getDisplayName(displayIndex:Int):String
function getDisplayX(displayIndex:Int):Int
function getDisplayY(displayIndex:Int):Int
function getDisplayWidth(displayIndex:Int):Int
function getDisplayHeight(displayIndex:Int):Int
function readDroppedFile(fileIndex:Int, maxBytes:Int, read:(name:String, bytes:haxe.io.Bytes) -> Void, failed:String -> Void):Void
function canClose():Bool
function close():Void
var onClose(default, set):Null<() -> Void>
```

- `new`: Creates the page's window over the canvas the application draws in, sizing its drawing buffer to the canvas's box at the ratio chosen.
  - `options`: The canvas's id, and whether it draws at the device's pixel ratio.
  - throws `String`: The page doesn't have a canvas with that id.

## DomWindowAdapterOptions

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx`](../src/helix/platform/adapters/window/dom/DomWindowAdapterOptions.hx), `import helix.platform.adapters.window.dom.DomWindowAdapterOptions;`

Represents what `DomWindowAdapter` is constructed over.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{canvasId:String, ?highDpi:Bool}
```

```haxe
final canvasId:String
final highDpi:Bool = false
```

- `canvasId`: Gets the id of the canvas the application draws in: what enters fullscreen or hides, and the drawing surface.
- `highDpi`: Gets whether the drawing buffer is the canvas's size times the device's pixel ratio, sharp on a dense screen at the ratio squared in pixels filled, or the canvas's logical size, one framebuffer pixel a CSS pixel, which the browser scales to the screen. False until set.

## Sdl3WindowAdapter

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapter.hx`](../src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapter.hx), `import helix.platform.adapters.window.sdl3.Sdl3WindowAdapter;`, implements `IWindow`

Provides `IWindow` on an SDL3 window, natively.

The window opens with the adapter, before the graphics adapter that draws in it. A request completes at a later `Sdl3EventsAdapter` poll, as SDL reports the window's matching event, or fails after a second without one: SDL doesn't report anything when the window manager ignores a request. Moves are refused where the compositor places windows (Wayland, XWayland); orientation is a page's alone. A dropped file is read from its path at the next poll.

```haxe
function new(options:Sdl3WindowAdapterOptions)
var framebufferWidth(get, never):Int
var framebufferHeight(get, never):Int
var pixelRatio(get, never):Float
var focused(get, never):Bool
var title(get, set):String
var width(get, never):Int
var height(get, never):Int
var safeAreaX(get, never):Int
var safeAreaY(get, never):Int
var safeAreaWidth(get, never):Int
var safeAreaHeight(get, never):Int
function requestSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function canMove():Bool
var x(get, never):Int
var y(get, never):Int
function requestPosition(x:Int, y:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function canFullscreen():Bool
var fullscreen(get, never):Bool
function requestFullscreen(enabled:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var orientation(get, never):Orientation
function requestOrientation(orientation:Orientation, ?done:() -> Void, ?failed:String -> Void):Bool
var visible(get, never):Bool
function requestVisible(visible:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var maximized(get, never):Bool
function requestMaximized(maximized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
var minimized(get, never):Bool
function requestMinimized(minimized:Bool, ?done:() -> Void, ?failed:String -> Void):Bool
function requestFocus(?done:() -> Void, ?failed:String -> Void):Bool
function setIcon(width:Int, height:Int, pixels:haxe.io.Bytes):Void
var opacity(get, never):Float
function requestOpacity(opacity:Float, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMinimumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function requestMaximumSize(width:Int, height:Int, ?done:() -> Void, ?failed:String -> Void):Bool
function getDisplayRefreshRate(displayIndex:Int):Float
var displayCount(get, never):Int
var displayIndex(get, never):Int
function requestDisplayIndex(displayIndex:Int, ?done:() -> Void, ?failed:String -> Void):Bool
var vsync(get, set):Bool
function getDisplayName(displayIndex:Int):String
function getDisplayX(displayIndex:Int):Int
function getDisplayY(displayIndex:Int):Int
function getDisplayWidth(displayIndex:Int):Int
function getDisplayHeight(displayIndex:Int):Int
function readDroppedFile(fileIndex:Int, maxBytes:Int, read:(name:String, bytes:haxe.io.Bytes) -> Void, failed:String -> Void):Void
function canClose():Bool
function close():Void
var onClose(default, set):Null<() -> Void>
```

- `new`: Opens the application's window.
  - `options`: The graphics adapter it is for, its samples, whether presenting waits for the display as it opens, and whether it is transparent.
  - throws `String`: SDL or the window can't be had.

## Sdl3WindowAdapterOptions

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapterOptions.hx`](../src/helix/platform/adapters/window/sdl3/Sdl3WindowAdapterOptions.hx), `import helix.platform.adapters.window.sdl3.Sdl3WindowAdapterOptions;`

Represents how `Sdl3WindowAdapter` opens its window.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{graphics:Sdl3WindowGraphics, ?msaaSampleCount:Int, ?vsync:Bool, ?transparent:Bool}
```

```haxe
final graphics:Sdl3WindowGraphics
final msaaSampleCount:Int = 1
final vsync:Bool = true
final transparent:Bool = false
```

- `graphics`: Gets the graphics adapter that draws in the window.
- `msaaSampleCount`: Gets the number of multisampling samples a pixel requests; 1 disables multisampling, the default. The GPU may use fewer.
- `vsync`: Gets whether presenting a frame waits for the display's refresh as the window opens: true, the default. False presents each frame as soon as it is drawn, and the frame may tear. GL's swap interval and SDL_GPU's present mode are set for it at their creation. `IWindow.vsync` changes it while the application runs.
- `transparent`: Gets whether the window is see-through where the drawn alpha is below 1, the desktop under it visible where the window system allows it; false by default, the window opaque.

## Sdl3WindowGraphics

*enum*, native (cpp) in [`libs/platform/src/helix/platform/adapters/window/sdl3/Sdl3WindowGraphics.hx`](../src/helix/platform/adapters/window/sdl3/Sdl3WindowGraphics.hx), `import helix.platform.adapters.window.sdl3.Sdl3WindowGraphics;`

Specifies the graphics adapter an SDL3 window is opened for.

- `Gl`: A GL 4.1 context, for `SokolGraphicsAdapter`.
- `Gpu`: Without a GL context, for `Sdl3GpuGraphicsAdapter`.
