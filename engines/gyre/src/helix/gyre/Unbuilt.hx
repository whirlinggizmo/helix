package helix.gyre;

/** The refusal of a member whose spec is agreed and that waits for Gyre's drawing or its UI, which a later step builds. */
@:noCompletion
@:allow(helix.gyre)
class Unbuilt {
	static function member(name:String):String
		return 'gyre: $name isn\'t built yet: it waits for Gyre\'s drawing';
}
