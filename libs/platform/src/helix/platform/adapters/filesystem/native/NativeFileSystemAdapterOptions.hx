package helix.platform.adapters.filesystem.native;

/** Represents the directory `NativeFileSystemAdapter` stores files in, and how. */
@:structInit
class NativeFileSystemAdapterOptions {
	/** Gets the directory, created when first written. */
	public final directory:String;

	/** Gets a value indicating whether writing, removing and clearing are refused, as for the files an application ships with; false by
		default. */
	public final readOnly:Bool = false;
}
