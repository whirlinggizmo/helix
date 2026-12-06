package helix.gyre;

import helix.services.audio.Audio;
import helix.services.audio.AudioGroup;
import helix.services.audio.Voice;

/** Pauses the voices the suspension stops, where they are, and resumes them once it ends.

	helix-services doesn't have a call that pauses a group's voices, so the audio's voices are read through `@:access` and each is paused
	(`Voice.paused`). It is applied each frame, so a voice started while the application is suspended is paused at the frame's start.
	A voice the application paused itself isn't resumed. */
@:noCompletion
@:allow(helix.gyre)
@:access(helix.services.audio.Audio)
class SuspendedVoices {
	final audio:Audio;
	// The voices paused by the suspension.
	final paused:Array<Voice> = [];

	function new(audio:Audio) {
		this.audio = audio;
	}

	// Pauses the voices in a group or under it, or every voice when `every` is set, and resumes the other voices it paused. A null group
	// without `every` resumes each voice it paused.
	function apply(group:Null<AudioGroup>, every:Bool):Void {
		for (voice in paused.copy())
			if (!voice.playing || !(every || isUnder(voice.group, group))) {
				paused.remove(voice);
				if (voice.playing)
					voice.paused = false;
			}
		if (!every && group == null)
			return;
		for (voice in audio.voices)
			if (!voice.paused && voice.playing && (every || isUnder(voice.group, group))) {
				voice.paused = true;
				paused.push(voice);
			}
	}

	static function isUnder(group:Null<AudioGroup>, above:Null<AudioGroup>):Bool {
		if (above == null)
			return false;
		while (group != null) {
			if (group == above)
				return true;
			group = group.parent;
		}
		return false;
	}
}
