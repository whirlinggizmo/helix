package helix.platform.adapters.audiodecoder.webaudio;

import haxe.io.Bytes;
import helix.platform.IAudioDecoder;

/** Provides `IAudioDecoder` in a browser page: decodeAudioData on an OfflineAudioContext created at the rate requested, which doesn't
	require a user gesture and resamples to its rate, in the file's channels; a file of more than 2 is rendered through a stereo
	OfflineAudioContext, which mixes it down by Web Audio's speaker rules. A rate a context can't accept fails the decode. */
class WebAudioDecoderAdapter implements IAudioDecoder {
	// A decoding context for each rate requested, created at its first decode.
	final contexts = new Map<Int, Dynamic>();
	var closed = false;

	/** Creates the decoder; the page's decoding contexts are created at the first decode at each rate. */
	public function new() {}

	public function decode(encoded:Bytes, sampleRate:Int, decoded:(samples:Bytes, channelCount:Int) -> Void, failed:String->Void):Void {
		var rate = sampleRate;
		var context = contexts.get(rate);
		if (context == null) {
			try
				context = js.Syntax.code("new (window.OfflineAudioContext || window.webkitOfflineAudioContext)(1, 1, {0})", rate)
			catch (error:Dynamic) {
				var why = 'Audio decode failed: decoding isn\'t available at $rate Hz: ${Std.string(error)}';
				js.Browser.window.setTimeout(() -> if (!closed) failed(why), 0);
				return;
			}
			contexts.set(rate, context);
		}
		// decodeAudioData detaches its input: a copy, as the caller retains its bytes.
		var data:js.lib.ArrayBuffer = encoded.getData().slice(0, encoded.length);
		function fail(error:Dynamic):Null<Dynamic> {
			if (!closed)
				failed("Audio decode failed: " + Std.string(error));
			return null;
		}
		context.decodeAudioData(data).then(buffer -> {
			if (buffer.numberOfChannels <= 2)
				deliver(buffer, decoded, failed);
			else {
				// Mixed down to stereo as Web Audio's destination mixes speakers.
				var mixer:Dynamic = js.Syntax.code("new (window.OfflineAudioContext || window.webkitOfflineAudioContext)(2, {0}, {1})", buffer.length, rate);
				var source:Dynamic = mixer.createBufferSource();
				source.buffer = buffer;
				source.connect(mixer.destination);
				source.start(0);
				mixer.startRendering().then(mixed -> {
					deliver(mixed, decoded, failed);
					return null;
				}, fail);
			}
			return null;
		}, fail);
	}

	// Interleaves a decoded buffer of 1 or 2 channels into samples clamped to -1 to 1, and delivers them.
	function deliver(buffer:Dynamic, decoded:(samples:Bytes, channelCount:Int) -> Void, failed:String->Void):Void {
		try {
			var frames:Int = buffer.length,
				count:Int = buffer.numberOfChannels;
			if (count < 1 || count > 2 || frames <= 0)
				throw "Unsupported decoded channels or length";
			var channels:Array<js.lib.Float32Array> = [for (c in 0...count) buffer.getChannelData(c)];
			var samples = Bytes.alloc(frames * count * 4);
			for (i in 0...frames)
				for (c in 0...count) {
					var value = channels[c][i];
					samples.setFloat((i * count + c) * 4, value < -1 ? -1 : value > 1 ? 1 : value);
				}
			if (!closed)
				decoded(samples, count);
		} catch (error:Dynamic)
			if (!closed)
				failed(Std.string(error));
	}

	// Doesn't deliver anything: the page's promises already resolve on the main thread.
	public function poll():Void {}

	public function dispose():Void
		closed = true;
}
