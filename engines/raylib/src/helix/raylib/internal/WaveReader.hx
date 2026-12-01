package helix.raylib.internal;

/** Reads a sound file's bytes into a wave for `LoadWaveAsync` and `LoadWaveFromMemoryAsync`: one for each kind of file, chosen as the
	application builds where its name is known (`WaveMacro`), so an application includes only the readers it names. Its result arrives at
	a later frame: `done` with the wave, or `failed` with raylib's message. */
@:noCompletion
typedef WaveReader = (fileType:String, data:haxe.io.Bytes, done:helix.raylib.Wave->Void, failed:String->Void) -> Void;
