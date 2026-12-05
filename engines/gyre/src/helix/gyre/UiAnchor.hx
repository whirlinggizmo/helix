package helix.gyre;

/** Specifies the point of a parent that a UI node is placed from, which is also the point of the node placed there.

	A node anchored `TopRight` with an x of -16 and a y of 16 has its top right corner 16 design pixels in from its parent's top
	right corner, and remains there when the window is resized. */
enum UiAnchor {
	TopLeft;
	Top;
	TopRight;
	Left;
	Center;
	Right;
	BottomLeft;
	Bottom;
	BottomRight;
}
