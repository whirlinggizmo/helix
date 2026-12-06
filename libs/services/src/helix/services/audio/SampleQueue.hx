package helix.services.audio;

import haxe.io.Bytes;
import helix.platform.IAudio;

/** Represents samples played as they are added (`Audio.createSampleQueue`), for sound an application generates as it proceeds.

	Samples added ahead of what is heard play back to back without a gap. A queue that runs out continues playing, silent, and resumes
	when more are added. It has one voice at a time, which plays in a group like any other: its group's volume, mute and fades apply.

	```haxe
	var queue = audio.createSampleQueue(1, 22050);
	queue.queueSamples(tone);
	var voice = queue.play(effects);
	// each frame, while fewer than a buffer's frames wait:
	if (queue.queuedFrameCount < 4096)
		queue.queueSamples(more());
	``` */
@:allow(helix.services.audio)
class SampleQueue {
	final audio:Audio;
	final output:IAudio;
	// The output's queue; disposed once released.
	final id:Int;
	var disposed = false;
	var voice:Null<Voice> = null;

	@:allow(helix.services.audio)
	function new(audio:Audio, output:IAudio, id:Int) {
		this.audio = audio;
		this.output = output;
		this.id = id;
	}

	/** Adds samples to the end of the queue.

		They are copied. Samples added while the queue doesn't have a voice wait for `play`. A partial frame at the end is ignored.

		@param samples  32-bit float PCM at the queue's rate, -1 to 1, interleaved when stereo.
		@throws String  When the queue is disposed. */
	public function queueSamples(samples:Bytes):Void {
		if (disposed)
			throw 'queueSamples on a disposed queue';
		output.queueSamples(id, samples);
	}

	/** Gets how many frames the queue contains that haven't been heard yet; 0 once it is disposed. */
	public var queuedFrameCount(get, never):Int;

	function get_queuedFrameCount():Int {
		return disposed ? 0 : output.getQueuedFrameCount(id);
	}

	/** Starts the queue playing what it contains and what is added to it.

		Playing it again stops its earlier voice and retains its samples. Its voice ends only when stopped, which discards the samples
		not yet heard. It can't be moved (`Voice.setPosition`).

		@param group  Optional. The group it plays in. Defaults to `Audio.master`.
		@param volume  Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
		@return  The voice.
		@throws String  When the queue is disposed. */
	public function play(?group:AudioGroup, volume = 1.):Voice {
		if (disposed)
			throw 'play on a disposed queue';
		// The output ends the earlier voice itself, retaining the samples, which stopping it would discard.
		if (voice != null)
			voice.ended = true;
		voice = audio.start(this, group, volume);
		return voice;
	}

	/** Stops its voice and releases the queue and its samples. Ignored once disposed. */
	public function dispose():Void {
		if (disposed)
			return;
		disposed = true;
		if (voice != null)
			voice.stop();
		voice = null;
		output.disposeQueue(id);
		audio.forget(this);
	}
}
