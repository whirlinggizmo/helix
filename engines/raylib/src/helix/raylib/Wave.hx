package helix.raylib;

/** Represents raylib's `Wave`: sound samples in memory, as `LoadWaveAsync` reads them and `LoadSoundFromWave` plays them.

	The samples are interleaved, a frame a sample for each channel, left first.

	A sample is 8-bit unsigned, 16-bit signed or 32-bit float, little-endian.

	The `Wave*` functions change a wave in place, as raylib's do through its pointer, replacing its fields. */
class Wave {
	/** Gets or sets the number of frames, a sample for each channel. */
	public var frameCount:Int;

	/** Gets or sets the frames a second. */
	public var sampleRate:Int;

	/** Gets or sets the bits in a sample: 8, 16 or 32. */
	public var sampleSize:Int;

	/** Gets or sets the number of channels: 1 is mono, 2 stereo. */
	public var channels:Int;

	/** Gets or sets the samples, or null when there aren't any. */
	public var data:Null<haxe.io.Bytes>;

	/** Creates a wave's record, its fields zero and its data null unless provided, as raylib's `Wave wave = { 0 }` is.

		@param frameCount  The number of frames.
		@param sampleRate  The frames a second.
		@param sampleSize  The bits in a sample.
		@param channels  The number of channels.
		@param data  Optional. The samples. */
	public function new(frameCount:Int = 0, sampleRate:Int = 0, sampleSize:Int = 0, channels:Int = 0, ?data:haxe.io.Bytes) {
		this.frameCount = frameCount;
		this.sampleRate = sampleRate;
		this.sampleSize = sampleSize;
		this.channels = channels;
		this.data = data;
	}
}
