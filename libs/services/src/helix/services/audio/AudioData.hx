package helix.services.audio;

/** Represents a sound decoded whole and stored as samples (`Audio.load`), or created from samples (`Audio.createAudioData`). It plays at
	once each time with `Audio.play`. */
@:allow(helix.services.audio)
class AudioData {
	// The output's clip; unloaded once released.
	final id:Int;
	var unloaded = false;

	function new(path:String, id:Int, channelCount:Int, duration:Float) {
		this.path = path;
		this.id = id;
		this.channelCount = channelCount;
		this.duration = duration;
	}

	/** Gets the path it was loaded from, or "" for data created from samples (`Audio.createAudioData`). */
	public var path(default, null):String;

	/** Gets the number of channels it plays, 1 (mono) or 2 (stereo). */
	public var channelCount(default, null):Int;

	/** Gets the sound's length in seconds. */
	public var duration(default, null):Float;
}
