package helix.services.assets;

import helix.log.Log;

/** Represents a call of the assets in flight, as the sources respond to it.

	It stores the abort of the step in flight, the last failure, and why the file is missing when that is more than not being found. A
	result that doesn't wait on anything of the platform's is delivered at the assets' next `poll`. */
@:noCompletion
class AssetRequest {
	/** Gets the path requested. */
	public final path:String;

	/** Gets a value indicating whether it was aborted. Once aborted, the request doesn't call anything more. */
	public var aborted(default, null) = false;

	/** Gets or sets the abort of the step in flight. */
	public var cancel:Null<Void->Void> = null;

	/** Gets or sets the last failure, reported when the file isn't in any source. */
	public var failure:Null<String> = null;

	/** Gets or sets why the file is missing, naming the path, when it is more than not being found in any asset source. */
	public var reason:Null<String> = null;

	final missing:Null<Void->Void>;
	final failed:Null<String->Void>;
	final requests:Array<AssetRequest>;
	final queue:Array<Void->Void>;

	/** Creates a request, which stays in requests while it is in flight and responds later through queue. Without missing, a missing
		file fails. */
	public function new(path:String, missing:Null<Void->Void>, failed:Null<String->Void>, requests:Array<AssetRequest>, queue:Array<Void->Void>) {
		this.path = path;
		this.missing = missing;
		this.failed = failed;
		this.requests = requests;
		this.queue = queue;
	}

	/** Returns a request of its own for another path, responding through the same assets' polls and not belonging to any load, so
		the new request remains running when this one is aborted. */
	public function detached(path:String):AssetRequest
		return new AssetRequest(path, null, null, [], queue);

	/** Calls f at the assets' next poll, unless the request is aborted first. */
	public function later(f:Void->Void):Void
		queue.push(() -> if (!aborted) f());

	/** Ends the request and calls f with the result. Doesn't do anything once aborted. */
	public function answer(f:Void->Void):Void {
		if (aborted)
			return;
		end();
		f();
	}

	/** Moves on to the next source by calling f, storing the optional message as the last failure. Doesn't do anything once
		aborted. */
	public function next(f:Void->Void, ?message:String):Void {
		if (aborted)
			return;
		if (message != null)
			failure = message;
		cancel = null;
		f();
	}

	/** Ends the request with its last failure, or as missing when there wasn't one: missing called and the reason logged, or without
		missing, the reason as the failure. Doesn't do anything once aborted. */
	public function fail():Void {
		if (aborted)
			return;
		end();
		var why = reason != null ? reason : '$path: file not found in any of the asset sources';
		if (failure == null && missing != null) {
			Log.info(why, "assets");
			missing();
			return;
		}
		var message = failure != null ? '$path: $failure' : why;
		if (failed != null)
			failed(message);
		else
			Log.warn(message, "assets");
	}

	/** Aborts the request and the step in flight. The request doesn't call anything more. */
	public function abort():Void {
		if (aborted)
			return;
		end();
		aborted = true;
		if (cancel != null)
			cancel();
	}

	function end():Void {
		requests.remove(this);
	}
}
