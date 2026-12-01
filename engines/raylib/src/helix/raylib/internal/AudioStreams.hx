package helix.raylib.internal;

import helix.platform.IPollable;

/** Stores the audio streams that have a callback (`SetAudioStreamCallback`), and tops each up once a frame, in helix-raylib's poll:
	raylib calls a stream's callback on its audio thread as the mixer requires frames, which a page can't execute Haxe on, so here the
	callback is called on the main thread until the stream contains two buffers ahead of what is heard. */
@:noCompletion
class AudioStreams implements IPollable {
	/** The streams with a callback, in the order they received one. */
	public final streams:Array<helix.raylib.AudioStream> = [];

	/** Creates it, empty. */
	public function new() {}

	/** Tops up every stream that is playing and not paused. */
	public function poll():Void {
		for (stream in streams.copy())
			helix.raylib.modules.RAudio.topUp(stream);
	}
}
