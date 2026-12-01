package helix.platform.adapters.shared;

/** Provides how adapters respond to their requests at the events' poll, never during the call that requested them: the window's, the
	mouse's lock and the clipboard's. Each request adds a check, executed after each `IEvents.poll` until it has responded. */
@:noCompletion
class PollAnswers {
	static var checks:Array<Void->Bool> = [];

	/** Adds a check, executed first after the next poll, so it never responds during the call that requested it. A request whose result
		is known at once adds a check that responds and returns true.

		@param check  Responds to the request when it can, returning whether it has. */
	public static function add(check:Void->Bool):Void
		checks.push(check);

	/** Executes every check added, retaining those that haven't responded; call after the events' poll. A check added during one is
		executed at the next poll. */
	public static function poll():Void {
		if (checks.length == 0)
			return;
		var due = checks;
		checks = [];
		var kept = [for (check in due) if (!check()) check];
		checks = kept.concat(checks);
	}
}
