package helix.gyre;

import helix.gyre.renderer.Renderer;
import helix.gyre.renderer.UiPass;
import helix.platform.GamepadButton;
import helix.platform.Sampling;
import helix.services.input.Actions;

/** Represents an on-screen stick for touch. The stick is displayed where a finger lands on the node's rectangle, away from any
	button. Four actions are set by how far the finger is moved from there, as a gamepad's stick sets them.

	When the finger is lifted, the stick is hidden and the actions are released. The actions are the ones bound to the keys and the
	gamepad's stick (`actions.computeVector("left", "right", "up", "down")`), so the application reads touch, keys and a gamepad
	the same way. A finger the stick claims isn't `Application.pointer`, so another finger taps the world meanwhile. */
class UiStick extends UiNode {
	/** Creates a stick that sets four actions.

		@param left  The action set by moving left.
		@param right  The action set by moving right.
		@param up  The action set by moving up.
		@param down  The action set by moving down. */
	public function new(left:String, right:String, up:String, down:String) {
		super();
		UiPass.install();
		UiInput.install();
		controlKind = UiNode.STICK_CONTROL;
		names = [left, right, up, down];
	}

	/** Gets or sets the distance the finger is moved to push the stick fully, in design pixels. 60 by default. */
	public var radius:Float = 60;

	// The ring's and the knob's colors.
	static inline final RING = 0x80e8e8e8;
	static inline final KNOB = 0xc0e8e8e8;
	// The buttons the four actions are bound through, in the order of names.
	static final BUTTONS = [GamepadButton.Left, GamepadButton.Right, GamepadButton.Up, GamepadButton.Down];

	// The four actions' names: left, right, up and down.
	final names:Array<String>;
	// Where the finger landed and where it is now, in design pixels.
	var originX = 0.;
	var originY = 0.;
	var fingerX = 0.;
	var fingerY = 0.;
	// The actions the stick is bound to, and the slot it is bound through.
	var boundActions:Null<Actions> = null;
	var slot = -1;

	override function pointerPress(x:Float, y:Float):Void {
		originX = fingerX = x;
		originY = fingerY = y;
	}

	override function pointerDrag(x:Float, y:Float):Void {
		fingerX = x;
		fingerY = y;
	}

	// The finger's offset from where it landed, as a fraction of the radius, its length at most 1.
	function offset():Array<Float> {
		var dx = fingerX - originX, dy = fingerY - originY;
		var length = Math.sqrt(dx * dx + dy * dy),
			reach = radius > 0 ? radius : 1;
		var k = length > reach ? 1 / length : 1 / reach;
		return [dx * k, dy * k];
	}

	override function updateActions(device:UiActions, actions:Actions, pressDown:Bool):Void {
		if (boundActions != actions) {
			unbind();
			if (slot < 0)
				slot = device.allocateSlot();
			for (i in 0...4)
				actions.bind(names[i], UiActions.binding(slot, BUTTONS[i]));
			boundActions = actions;
		}
		if (grabbedBy == -2)
			return;
		var o = offset();
		device.setValue(slot, GamepadButton.Left, -o[0]);
		device.setValue(slot, GamepadButton.Right, o[0]);
		device.setValue(slot, GamepadButton.Up, -o[1]);
		device.setValue(slot, GamepadButton.Down, o[1]);
	}

	// While a finger is down on it: a ring where the finger landed, its radius the stick's, and a knob under the finger, within the ring.
	override function draw(renderer:Renderer, opacity:Float):Void {
		if (grabbedBy == -2)
			return;
		var quads = renderer.useQuads();
		var o = offset(), knob = radius * .4;
		var ring = renderer.useDisk(true), disk = renderer.useDisk(false);
		quads.add(ring, Sampling.LINEAR, originX - radius, originY - radius, originX + radius, originY + radius, 0, 0, 1, 1, RING, opacity);
		var x = originX + o[0] * radius, y = originY + o[1] * radius;
		quads.add(disk, Sampling.LINEAR, x - knob, y - knob, x + knob, y + knob, 0, 0, 1, 1, KNOB, opacity);
	}

	// The actions' bindings removed.
	function unbind():Void {
		if (boundActions != null)
			for (i in 0...4)
				boundActions.unbind(names[i], UiActions.binding(slot, BUTTONS[i]));
		boundActions = null;
	}

	override function disposeTree():Void {
		super.disposeTree();
		unbind();
	}
}
