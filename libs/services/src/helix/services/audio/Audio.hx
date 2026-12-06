package helix.services.audio;

import haxe.io.Bytes;
import helix.log.Log;
import helix.platform.IAudio;
import helix.platform.IAudioDecoder;
import helix.platform.IPollable;
import helix.platform.ISystem;
import helix.services.assets.Assets;

/** Provides sounds by path, played as voices in groups whose volumes and fades apply to every voice in them.

	A sound is loaded in one of two ways. `load` decodes it whole into `AudioData`, for short sounds played often, and `play` plays it.
	`stream` opens an `AudioStream`, read as it plays, for music and other long sounds, and `playStream` plays it. `createAudioData`
	creates data from samples, and `createSampleQueue` a queue that plays samples as they are added. Each playing is a `Voice`.
	Every group is under `master`.

	The application calls `poll` once a frame, which steps the fades and releases voices that ended. A fade proceeds in real time from
	when it starts, whether or not anything is heard yet. In a page, sound starts with the player's first key, click or tap
	(`IAudio.running`), so a fade started before then may already have ended.

	```haxe
	var effects = audio.createGroup();
	var music = audio.createGroup();
	audio.load("jump.wav", data -> jump = data);
	audio.stream("music.ogg", stream -> audio.playStream(stream, music, true, 0).fadeTo(0.5, 2));
	audio.play(jump, effects);
	audio.master.muted = true;
	``` */
class Audio implements IPollable {
	final output:IAudio;
	final decoder:IAudioDecoder;
	final assets:Assets;
	final system:ISystem;
	final groups:Array<AudioGroup> = [];
	final clips:Array<AudioData> = [];
	final streams:Array<AudioStream> = [];
	// What unloads every stream, installed by the first `stream`, so `dispose` doesn't link any of the output's streaming in an
	// application that never streams.
	var unloadStreams:Null<Void->Void> = null;
	final queues:Array<SampleQueue> = [];
	var voices:Array<Voice> = [];
	var disposed = false;

	/** Creates the audio over the platform's output, with `master` as its only group.

		@param output  The platform's sound output.
		@param decoder  The platform's decoder, for sounds loaded whole.
		@param assets  The assets that sounds are located in by path.
		@param system  The platform's system, whose monotonic time (`getTime`) times the fades. */
	public function new(output:IAudio, decoder:IAudioDecoder, assets:Assets, system:ISystem) {
		this.output = output;
		this.decoder = decoder;
		this.assets = assets;
		this.system = system;
		master = new AudioGroup(this, null);
		groups.push(master);
	}

	/** Gets the group that every other group is under. Its volume and `muted` apply to every voice. */
	public var master(default, null):AudioGroup;

	/** Creates a group, such as music or effects, with its own volume.

		@param parent  Optional. The group it is under. Defaults to `master`.
		@return  The group, at volume 1. */
	public function createGroup(?parent:AudioGroup):AudioGroup {
		var group = new AudioGroup(this, parent == null ? master : parent);
		groups.push(group);
		return group;
	}

	/** Loads a sound whole, so it plays at once each time.

		The file is read through `Assets.load`, decoded, and stored as samples.

		@param path  The file's path in `Assets`. The file is WAV, Ogg Vorbis, MP3 or FLAC.
		@param loaded  Receives the sound's data.
		@param failed  Optional. Receives why the sound can't be loaded or decoded. When omitted, the failure is logged with the path.
		@return  The abort: the call's callbacks aren't called after it. */
	public function load(path:String, loaded:AudioData->Void, ?failed:String->Void):Void->Void {
		var aborted = false;
		// Decoded at 44100 Hz, the rate a clip plays at.
		var abortLoad = assets.read(path, bytes -> decoder.decode(bytes, 44100, (samples, channelCount) -> {
			if (aborted || disposed)
				return;
			var clip = try clipOf(path, samples, channelCount) catch (e:Dynamic) {
				fail(failed, path, Std.string(e));
				return;
			}
			loaded(clip);
		},
			message -> if (!aborted) fail(failed, path, message)), message -> if (!aborted) report(failed, message));
		return () -> {
			aborted = true;
			abortLoad();
		};
	}

	/** Opens a sound to be played as it is read, never stored whole.

		The file is located through `Assets.locate`. A file system's file is read where it is. A server's file is read from its stored
		copy, or played as it downloads while the copy is stored.

		@param path  The file's path in `Assets`.
		@param opened  Receives the stream, once enough of it has arrived to start.
		@param failed  Optional. Receives why the sound can't be located or opened. When omitted, the failure is logged with the path.
		@return  The abort: the call's callbacks aren't called after it. */
	public function stream(path:String, opened:AudioStream->Void, ?failed:String->Void):Void->Void {
		var aborted = false, abortOpen:Null<Void->Void> = null;
		var abortLocate = assets.locate(path, (source, release) -> {
			if (aborted || disposed) {
				release();
				return;
			}
			abortOpen = output.openStream(source, stream -> {
				var made = new AudioStream(output, path, stream, release);
				// Natively a download from a server starts with its last bytes (Assets.tailOf), its length read once its start arrives too.
				#if !js
				switch source {
					case Downloading(growing):
						var tail = assets.tailOf(growing);
						if (tail != null) made.measureFrom(growing, tail);
					case _:
				}
				#end
				streams.push(made);
				if (unloadStreams == null)
					unloadStreams = () -> for (each in streams.copy())
						unloadStream(each);
				opened(made);
			}, message -> {
				release();
				fail(failed, path, message);
			});
		}, message -> if (!aborted) report(failed, message));
		return () -> {
			aborted = true;
			abortLocate();
			if (abortOpen != null)
				abortOpen();
		};
	}

	/** Creates a sound's data from samples, stored whole as loaded data is.

		The samples are copied. A partial frame at the end is ignored.

		@param samples  32-bit float PCM at 44100 Hz, -1 to 1, interleaved when stereo: the platform's clip format (`IAudio.createClip`).
		@param channelCount  The channels, 1 (mono) or 2 (stereo).
		@return  The data, its path "".
		@throws String  When channelCount isn't 1 or 2, or the samples don't contain a whole frame. */
	public function createAudioData(samples:Bytes, channelCount:Int):AudioData {
		return clipOf("", samples, channelCount);
	}

	/** Creates a queue, which plays samples as they are added to it, at its own rate.

		@param channelCount  The channels, 1 (mono) or 2 (stereo).
		@param sampleRate  The samples' rate in frames a second, 8000 to 96000; the platform resamples them.
		@return  The queue, empty.
		@throws String  When channelCount or sampleRate is out of range. */
	public function createSampleQueue(channelCount:Int, sampleRate:Int):SampleQueue {
		var queue = new SampleQueue(this, output, output.createQueue(channelCount, sampleRate));
		queues.push(queue);
		return queue;
	}

	/** Starts a sound's data playing.

		@param data  The data, from `load` or `createAudioData`.
		@param group  Optional. The group it plays in. Defaults to `master`.
		@param loop  Optional. True to play it again from the start each time it ends. Defaults to false.
		@param volume  Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
		@return  The voice, which changes or stops the sound.
		@throws String  When the data is null or unloaded. */
	public function play(data:AudioData, ?group:AudioGroup, loop = false, volume = 1.):Voice {
		if (data == null || data.unloaded)
			throw data == null ? 'play requires audio data' : '${data.path} is unloaded';
		if (group == null)
			group = master;
		var heard = heardIn(group, volume);
		return voiceOf(output.playClip(data.id, loop, heard), data, null, group, volume, heard);
	}

	/** Starts a stream playing.

		@param stream  The stream, from `stream`.
		@param group  Optional. The group it plays in. Defaults to `master`.
		@param loop  Optional. True to play it again from the start each time it ends. Defaults to false.
		@param volume  Optional. The voice's own volume, 0 to 1, before its groups' volumes apply. Defaults to 1.
		@return  The voice, which changes or stops the sound.
		@throws String  When the stream is null or unloaded. */
	public function playStream(stream:AudioStream, ?group:AudioGroup, loop = false, volume = 1.):Voice {
		if (stream == null || stream.unloaded)
			throw stream == null ? 'playStream requires a stream' : '${stream.path} is unloaded';
		if (group == null)
			group = master;
		var heard = heardIn(group, volume);
		return voiceOf(output.playStream(stream.id, loop, heard), null, stream, group, volume, heard);
	}

	// A queue's voice, in its group (SampleQueue.play).

	@:allow(helix.services.audio)
	function start(queue:SampleQueue, group:Null<AudioGroup>, volume:Float):Voice {
		if (group == null)
			group = master;
		var heard = heardIn(group, volume);
		return voiceOf(output.playQueue(queue.id, heard), null, null, group, volume, heard);
	}

	// A queue disposed (SampleQueue.dispose).

	@:allow(helix.services.audio)
	function forget(queue:SampleQueue):Void {
		queues.remove(queue);
	}

	function voiceOf(id:Int, data:Null<AudioData>, stream:Null<AudioStream>, group:AudioGroup, volume:Float, heard:Float):Voice {
		var voice = new Voice(this, output, id, data, stream, group, volume);
		voice.sent = heard;
		if (id != 0)
			voices.push(voice);
		return voice;
	}

	static function heardIn(group:AudioGroup, volume:Float):Float {
		var heard = volume * group.heard();
		return heard > 0 ? (heard < 1 ? heard : 1) : 0;
	}

	// A clip from samples, its length counted from them.
	function clipOf(path:String, samples:Bytes, channelCount:Int):AudioData {
		var clip = output.createClip(samples, channelCount);
		var frames = Std.int(samples.length / (4 * channelCount));
		var made = new AudioData(path, clip, channelCount, frames / 44100);
		clips.push(made);
		return made;
	}

	/** Unloads a sound's data. Its voices stop, and the memory that contains it is released.

		Ignored for data already unloaded.

		@param data  The data. */
	public function unload(data:AudioData):Void {
		if (data.unloaded)
			return;
		data.unloaded = true;
		for (voice in voices)
			if (voice.data == data)
				voice.stop();
		output.disposeClip(data.id);
		clips.remove(data);
	}

	/** Unloads a stream. Its voices stop, and the file it is read from is released.

		Ignored for a stream already unloaded.

		@param stream  The stream. */
	public function unloadStream(stream:AudioStream):Void {
		if (stream.unloaded)
			return;
		stream.unloaded = true;
		for (voice in voices)
			if (voice.stream == stream)
				voice.stop();
		output.disposeStream(stream.id);
		stream.release();
		streams.remove(stream);
	}

	/** Steps the fades to the current time and releases the voices that ended.

		Call it once a frame. */
	public function poll():Void {
		var time = now();
		for (group in groups)
			group.step(time);
		voices = [for (voice in voices) if (voice.step(time)) voice];
	}

	/** Stops every voice, unloads all data and every stream, and disposes every queue.

		Call it before disposing the output, decoder and `Assets` it was provided. */
	public function dispose():Void {
		for (voice in voices)
			voice.stop();
		voices = [];
		for (clip in clips.copy())
			unload(clip);
		if (unloadStreams != null)
			unloadStreams();
		for (queue in queues.copy())
			queue.dispose();
		disposed = true;
	}

	/** Returns the real seconds that fades are timed by. */
	@:allow(helix.services.audio)
	function now():Float
		return system.getTime();

	static function fail(failed:Null<String->Void>, path:String, message:String):Void
		report(failed, '$path: $message');

	// Assets' failures already name the path.
	static function report(failed:Null<String->Void>, message:String):Void {
		if (failed != null)
			failed(message);
		else
			Log.warn(message, "audio");
	}
}
