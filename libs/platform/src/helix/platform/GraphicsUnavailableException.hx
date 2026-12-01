package helix.platform;

/** Represents the error a graphics adapter throws when the GPU API it draws through is missing, such as WebGL2 in a browser without it.

	A caller can distinguish this error from a failure in the application's own code, and report the platform as unsupported. */
class GraphicsUnavailableException extends haxe.Exception {}
