package helix.platform;

/** Specifies the device's tilt status (`Event.TiltState`, after `ITilt.requestAccess`). */
enum TiltStatus {
	/** Not read: it was never requested, or it was disabled. */
	Off;

	/** Waiting for the next tap, where a page requests permission. */
	WaitingForTap;

	/** Requested, and listening. The first reading sets the tilt to On. After a second and a half without a reading, the status is
		Unavailable. */
	Starting;

	/** Read: `Tilt` events arrive. */
	On;

	/** Permission was refused. */
	Refused;

	/** The device doesn't report readings: the device doesn't have a sensor, or its sensors didn't respond, or sensors aren't read on this
		target. */
	Unavailable;

	/** The page isn't secure (not HTTPS), so the browser doesn't report readings. */
	NeedsHttps;
}
