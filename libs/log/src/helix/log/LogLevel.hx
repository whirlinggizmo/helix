package helix.log;

/** Specifies how much a log message matters.

	`Log.level` and a tag's own level permit what's at or above them. A level reads as its name when traced or interpolated. */
enum abstract LogLevel(Int) to Int {
	/** Detail for locating a fault, written in debug builds and omitted from a release build. */
	var Debug;

	/** What happened, worth knowing. */
	var Info;

	/** A problem occurred and the application continued. */
	var Warning;

	/** Something failed that the application may not recover from. */
	var Error;

	/** Set as `Log.level` or a tag's level, doesn't permit any message. */
	var Off;

	/** Returns the level's name.

		@return  "Debug", "Info", "Warning", "Error" or "Off". */
	public function toString():String
		return switch (cast this : LogLevel) {
			case Debug: "Debug";
			case Info: "Info";
			case Warning: "Warning";
			case Error: "Error";
			case Off: "Off";
		}
}
