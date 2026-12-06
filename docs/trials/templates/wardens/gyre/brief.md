Build the game in `{DIR}/spec.md` in Haxe, using **Gyre**, helix's retained engine.

- **Gyre.** An application is a set of scenes, each a tree of 3D nodes and a tree of UI nodes, played by a loop that the engine owns. Gyre is a draft: its types and doc comments, without an implementation, so the program is compiled, not run. Start with `{DIR}/docs/gyre/llms.txt`, a one-page summary. Its README is `{DIR}/docs/gyre/README.md`, and its sources are in `{DIR}/docs/gyre/src/helix/gyre/`, whose doc comments are its spec. Don't change them.
- **The libraries under it.** Gyre uses helix's libraries unchanged: helix-services (sounds, input actions, saves, images, fonts, models), helix-tweens, helix-math and helix-geometry, with helix-platform under them. Their API references are in `{DIR}/docs/<library>/`, and `{DIR}/docs/services/llms.txt` is a one-page summary of helix-services.
- **Docs:** read nothing else about Gyre or the libraries: no library sources, no other documentation, no web.
- **Assets:** the game's files are in `{DIR}/assets/`. The program names them by their paths from this directory, as `"assets/characters/Adventurer_Body.glb"`.
- **Building:** in `{DIR}`, `haxe build.hxml` compiles the program to JavaScript. Nothing is run. You may add to `build.hxml`. Build as often as you like.
- **Touch:** write the touch controls as the spec says.
- **Writing:** write to `{DIR}` only: the game's `.hx` files (`Main.hx` and what it imports), its shaders, and `build.hxml`, then `NOTES.md` with each compile error you hit, in order, and what you changed for it; each place Gyre had no call for what the spec asks, and what you did instead; each place you guessed or weren't sure what a call does (when to call it, what a value means, what it covers); and anything you'd change in Gyre's API.
- **Budget:** stop at 90 minutes or when the program compiles and meets the spec as far as you can tell without running it, whichever comes first, and reply with one line saying which.
