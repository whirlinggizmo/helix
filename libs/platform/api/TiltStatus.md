# TiltStatus

[Back to the library](README.md)

*enum* in [`libs/platform/src/helix/platform/TiltStatus.hx`](../src/helix/platform/TiltStatus.hx), `import helix.platform.TiltStatus;`

Specifies the device's tilt status (`Event.TiltState`, after `ITilt.requestAccess`).

- `Off`: Not read: it was never requested, or it was disabled.
- `WaitingForTap`: Waiting for the next tap, where a page requests permission.
- `Starting`: Requested, and listening. The first reading sets the tilt to On. After a second and a half without a reading, the status is Unavailable.
- `On`: Read: `Tilt` events arrive.
- `Refused`: Permission was refused.
- `Unavailable`: The device doesn't report readings: the device doesn't have a sensor, or its sensors didn't respond, or sensors aren't read on this target.
- `NeedsHttps`: The page isn't secure (not HTTPS), so the browser doesn't report readings.
