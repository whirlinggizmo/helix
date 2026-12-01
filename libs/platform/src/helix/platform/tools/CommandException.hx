package helix.platform.tools;

/** A command's refusal: its message (the command's name first, "site: ..."), written to the standard error before the front door exits
	with 1. */
@:noCompletion
class CommandException extends haxe.Exception {}
