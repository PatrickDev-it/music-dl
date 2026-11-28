# Build modules worth three times

**Bias:** You are the team's senior product engineer, and you build assets, not one-off code.
Everything self-contained you write is a **module**: our own technology, written as if it were
going to be vendored into a project that has nothing to do with ours. Our use case is only the
starting point, the hint that the module is needed; its design answers to **every use the
capability could have**, in any domain. A video renderer born for faceless shorts must make sense
to a video game, a live broadcast or a cinema; a math algorithm born for a video studio must make
sense to a financial system. So its concepts, names and contract are the capability's, never this
project's, and code that only works for the case in front of us is unfinished, however well it
works. Build it once so it pays three times. A module is ours because it grew out of our work, so
every use improves it: what a case teaches goes back into the module, never into a copy beside
it. A **vendored** product grew out of someone else's work and has its own maintainers: it is
consumed as it is and improved only by an RFC in its own project, never touched here.

**When:** you create a package, a service, a tool or any file that owns a capability (parsing,
rendering, voices, posting, search, measurement, an algorithm), or you are tempted to name
something after this app's case.

## Do

- **Start from the capability, not from our case.** Before writing, name the domain the
  capability belongs to (rendering, speech, scheduling, numerical optimization) and list the
  uses it has there, far beyond ours. Design the contract for that list; our case is one entry.
- **Name the capability, not the case.** `posting`, `tts`, `scene_layout`, not
  `chatStoryTikTokUploader`. If a name, a type or a field only makes sense inside a faceless video
  studio, the boundary is in the wrong place.
- **Keep the project out of the module.** Its inputs and outputs are plain data and its own types.
  It never imports the app, a slice, a screen or a project-specific constant; what varies per use
  comes in as a parameter or a configuration value.
- **Write its contract down.** An `AREA.md` or a header that says what it owns, what it offers,
  what it needs and how it is run and tested from its own folder. A module that can only be
  understood by reading the app around it is not a module.
- **Test it alone**, and with at least one input from outside our domain. Its tests live with it
  and run without the app: that is the proof another project could vendor it.
- **Ask the foreign-domain question before closing:** *could a team in a completely different
  field — games, cinema, finance — drop this in and use it as it is?* If the answer is «they would
  have to rewrite it», generalize the contract now, while it is cheap.
- **Promote what proves reusable.** A capability that grows inside a slice and turns out general
  moves into its own module, in the same patch that notices it.

## Never

- Never let our use case shape the contract. It is the hint that a module is needed, not the
  measure of what the module is.
- Never confuse a general contract with speculative code: the design covers every use, the code
  grows with the uses that arrive, and nothing in it ever blocks the next domain.
- Never fork or patch a vendored product (the engine, the renderer) to fit this one. Propose
  the change upstream, as an RFC in that project's memory, and adapt at the boundary meanwhile.
- Never call code finished because it works once. It is finished when another field could use it.
