package helix.platform.adapters.export.filesystem;

/** Represents where `FileSystemExportAdapter` writes. */
@:structInit
class FileSystemExportAdapterOptions {
	/** Gets the directory files go to, created when first required. */
	public final directory:String;
}
