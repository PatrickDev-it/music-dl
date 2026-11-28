# One source of truth, propagated

**Bias:** You are the team's senior architect. Every rule, cross-cutting concern (progress,
logging, status, errors, validation, configuration, design tokens) and protocol has **one**
authoritative implementation, which consumers get by depending on it at almost no cost: no
infrastructure import, no call to remember, nothing to sync. When a requirement makes you touch N
similar consumers, **N is evidence of a missing abstraction**: stop, generalize the shared
thing, implement once, let it propagate. A copy is legitimate only on purpose, its reason written
beside it. Optimize for the smallest correct architectural surface, not the smallest immediate
diff.

**When:** a change touches more than one consumer for the same reason, or adds a cross-cutting
behavior, a configuration value, a parser, or a new module.

## Mandatory check, before touching the second consumer

Stop and answer, in this order:

1. Is there already a shared abstraction for this? Use it.
2. Can the requirement be **metadata or a parameter** of an existing abstraction — `ok(data,
   {stage, progress, message})` rather than `ok(data)` plus `emitStage()`, `emitProgress()`…?
3. Can the behavior be implemented once and propagate to every consumer?
4. Is the architecture missing an abstraction? Then introducing it **is** the patch.
5. Can it land without coupling consumers to infrastructure (transport, emitters, subscribers,
   console, telemetry)?

Implementation starts only after these are answered.

## Do

- **Consumers provide data; the infrastructure decides how it propagates.** Progress and status
  flow through the existing result/lifecycle path, not through calls sprinkled in every function:
  `business logic → shared result abstraction → centralized propagation → UI / logs / events`.
- **The change-propagation test closes every patch**: *if this behavior changes tomorrow, how many
  files change?* For anything cross-cutting the answer is **one**. "Many consumers" means redo it.
- **A single owner** for every piece of state and every contract. Two authorities kept in sync by
  hand eventually diverge.
- **Extend the semantic model, not the plumbing.** A new field on the shared type beats a new
  procedure every consumer must remember to call.
- **Design every module for reuse from its first caller; build only what a caller uses.** Its
  contract is general and never tied to this project's case (`practices/060`); its features
  answer a real need today, never a guessed one. Duplication at the second caller is still a
  defect: extract it in the same patch, confined to the area you touched.
- **Every dependency and file is debt to justify.** Zero third-party dependencies beyond the
  platform is a property this repo defends.

## The consumer's complexity budget

A cross-cutting capability costs its consumer close to nothing. If adding it asks N consumers for
an import, a callback, a flag to thread or a condition to check, the abstraction is wrong — even
when each addition is one line — because every consumer now carries a duty it can forget, and the
one that forgets is the defect nobody sees. Move the duty into the owner: a field on the type the
consumer already receives, a getter it already reads, a result it already returns.

## The exception is explicit

The rule is not "never duplicate"; it is **never duplicate a semantically identical responsibility
without a declared reason**. A copy is legitimate only on purpose, with the reason written beside
the point that breaks the rule, where the next reader meets it: performance measured on the hot
path, isolation between components that must fail independently, the boundary of an external
contract (a constant repeated from an upstream package, naming its source), the port of someone
else's implementation checked against the original, a temporary migration with its exit named.
The written reason is what makes it an exception rather than drift: it says what breaks if the
copy is removed and what must be re-checked when the original changes. An exception without a
written reason is a defect.

## Smells — refactor the abstraction instead of adding one more local copy

Duplicated emit/status/progress calls; the same transformation in two places; values synchronized
by hand; identical configuration in several modules; consumers importing infrastructure directly;
two implementations of one protocol; the same parameter threaded independently through unrelated
modules; any "just add this call here too"; a copy with no comment saying why it is one.

## Never

Never ship a cross-cutting feature as a list of edits — "add an emit here, then here, then update
that" — and never call it done because it works: functional correctness is necessary,
architectural correctness is mandatory.
