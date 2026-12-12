# ContactEventQueue

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ContactEventQueue.hx`](../src/helix/jolt/ContactEventQueue.hx), `import helix.jolt.ContactEventQueue;`, extends `ContactListener`

Represents a listener recording the contacts of a step, read after the step: an extra of helix-jolt's, in place of Jolt's `ContactListener` calls performed during it.

```haxe
var contacts = new ContactEventQueue(1024);
physicsSystem.SetContactListener(contacts);
var event = new ContactEvent();
// each frame:
jolt.Step(1 / 60, 1);
for (i in 0...contacts.GetNumEvents()) {
	contacts.GetEvent(i, event);
	if (event.mType == EContactEventType_Added && event.mBodyID1 == pickup)
		collect(event.mBodyID2);
}
```

`JoltInterface.Step` empties the queue before the step, and the step populates it, in the order the contacts were detected, which is the same natively and in a page. The events cross from the module in one copy after the step.

```haxe
function new(inMaxEvents:Int, ?inRecordPersisted:Bool = false)
function GetNumEvents():Int
function GetEvent(inIndex:Int, ?out:ContactEvent):ContactEvent
function GetNumDroppedEvents():Int
```

- `new`: Creates an empty queue.
  - `inMaxEvents`: The most events a step records: a pair of bodies starting to touch is one event, and stopping another. A step's events past it are counted by `GetNumDroppedEvents`.
  - `inRecordPersisted`: Optional. Whether `EContactEventType_Persisted` events are recorded, one a touching pair a step; defaults to false.
- `GetNumEvents`: Returns the number of events of the last step.
  - returns: The count.
- `GetEvent`: Returns an event of the last step.
  - `inIndex`: The event's index, 0 to `GetNumEvents() - 1`.
  - `out`: Optional. The event to populate; a new one when omitted.
  - returns: The event.
- `GetNumDroppedEvents`: Returns the number of events of the last step past `inMaxEvents`, which were not recorded.
  - returns: The count.
