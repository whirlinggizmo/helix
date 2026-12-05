package helix.services.audio;

import helix.math.MathTools;
import haxe.io.Bytes;
import helix.formats.audio.AudioHeader;
import helix.platform.GrowingSource;
import helix.platform.IAudio;

/** Represents a sound read from its file as it plays (`Audio.stream`), never stored whole. It is played with `Audio.playStream`. */
@:allow(helix.services.audio)
class AudioStream {
	/** The bytes from a file's start that its length is read from. */
	static inline final START = 65536;

	final output:IAudio;
	// The output's stream, and what releases its located file; unloaded once released.
	final id:Int;
	final release:Void->Void;
	var unloaded = false;
	// Its length once known, from a download's tail or the platform.
	var seconds = 0.;
	// Natively, a stream downloading in two parts: what reads its length from its start and its last bytes once its start has arrived,
	// -1 until then (`measureFrom`); null for any other stream, so only an application streaming from a server links the headers'
	// reading.
	var measure:Null<Void->Float> = null;

	function new(output:IAudio, path:String, id:Int, release:Void->Void) {
		this.output = output;
		this.path = path;
		this.id = id;
		this.release = release;
		channelCount = output.getStreamChannelCount(id);
	}

	/** Gets the path it was opened from. */
	public var path(default, null):String;

	/** Gets the number of channels it plays, 1 (mono) or 2 (stereo), or 0 when the platform can't determine them
		(`IAudio.getStreamChannelCount`). */
	public var channelCount(default, null):Int;

	/** Gets the stream's length in seconds, or 0 while it isn't known.

		The length is the platform's (`IAudio.getStreamDuration`), which may arrive later. A stream downloading from a server has its
		length once the file's start and its last 64 KiB have arrived, which `Assets` fetches first. */
	public var duration(get, never):Float;

	function get_duration():Float {
		if (seconds > 0 || unloaded)
			return seconds;
		if (measure != null) {
			var read = measure();
			if (read >= 0) {
				measure = null;
				seconds = read;
				if (seconds > 0)
					return seconds;
			}
		}
		var known = output.getStreamDuration(id);
		if (known > 0)
			seconds = known;
		return known;
	}

	// Has the length read from a download's start and its last bytes, once its start has arrived (`Audio.stream`, natively).
	function measureFrom(growing:GrowingSource, tail:Bytes):Void {
		measure = () -> {
			if (growing.received < MathTools.min(START, growing.total - tail.length))
				return -1;
			var start = growing.bytes.sub(0, MathTools.min(START, growing.received));
			return AudioHeader.readDuration(start, tail, growing.total);
		};
	}
}
