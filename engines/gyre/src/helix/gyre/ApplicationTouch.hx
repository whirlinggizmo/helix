package helix.gyre;

/** Installs touch in an application that reads `Application.touched`: as it starts, so a touch from then on is counted, or sooner when
	it is read sooner. An application that doesn't read it doesn't include touch. */
@:noCompletion
@:allow(helix.gyre)
class ApplicationTouch {
	static function __init__():Void
		Application.installOnStart(install);

	// Touch's adapter constructed, which adds its events to the frame's.
	static function install(application:Application):Void
		application.useTouch();
}
