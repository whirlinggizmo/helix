package helix.gyre;

import helix.platform.Device;
import helix.platform.ISystem;

/** The platform's system, its time the seconds the application has played: advanced by each frame that isn't suspended, so a scene's
	`Time` and its timers stop while the application is suspended, and the time suspended is discarded. The rest is the platform's. */
@:noCompletion
@:allow(helix.gyre)
class PlayClock implements ISystem {
	final system:ISystem;
	// The seconds played.
	var seconds = 0.;

	function new(system:ISystem) {
		this.system = system;
		company = system.company;
		product = system.product;
	}

	public var company(default, null):String;
	public var product(default, null):String;
	public var device(get, never):Device;

	function get_device():Device
		return system.device;

	public function getOption(name:String):Null<String>
		return system.getOption(name);

	public function getMemoryBytes():Float
		return system.getMemoryBytes();

	public function getTime():Float
		return seconds;

	public function getApplicationDirectory():String
		return system.getApplicationDirectory();

	public function getDataDirectory():String
		return system.getDataDirectory();

	public function getCacheDirectory():String
		return system.getCacheDirectory();

	public function openUrl(url:String):Bool
		return system.openUrl(url);
}
