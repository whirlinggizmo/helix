package helix.raylib;

/** Represents raylib's `Music`: a sound played as it is read, never stored whole, through helix-services' `Audio.stream`. */
class Music {
	/** Gets or sets a value indicating whether the music starts again from its beginning when it ends. Defaults to true, as raylib's. */
	public var looping = true;

	/** Gets the number of frames, at 44100 a second, or 0 until the length is known (`GetMusicTimeLength`). */
	public var frameCount(get, never):Int;

	function get_frameCount():Int {
		return stream == null ? 0 : Math.round(stream.duration * 44100);
	}

	// The service's stream once opened; its voice; whether a play waits for it to open; its settings; its open's abort; where a
	// seek before it plays positions it, -1 when there isn't one.
	@:allow(helix.raylib)
	var stream:Null<helix.services.audio.AudioStream> = null;
	@:allow(helix.raylib)
	var voice:Null<helix.services.audio.Voice> = null;
	@:allow(helix.raylib)
	var waiting = false;
	@:allow(helix.raylib)
	var volume = 1.;
	@:allow(helix.raylib)
	var pitch = 1.;
	@:allow(helix.raylib)
	var pan = .5;
	@:allow(helix.raylib)
	var failed = false;
	@:allow(helix.raylib)
	var cancel:Null<Void->Void> = null;
	@:allow(helix.raylib)
	var seek = -1.;

	@:allow(helix.raylib)
	function new() {}
}
