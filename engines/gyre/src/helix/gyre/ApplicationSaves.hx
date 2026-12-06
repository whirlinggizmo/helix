package helix.gyre;

import helix.services.saves.Saves;

/** Installs the saves in an application that reads `Application.saves`: as it starts, so they are loaded before the first scene's
	`preload`, or sooner when they are read sooner. An application that doesn't read them doesn't include them. */
@:noCompletion
@:allow(helix.gyre)
class ApplicationSaves {
	static function __init__():Void
		Application.installOnStart(application -> application.useSaves());

	// The application's saves, installed on the first call.
	static function install(application:Application):Saves
		return application.useSaves();
}
