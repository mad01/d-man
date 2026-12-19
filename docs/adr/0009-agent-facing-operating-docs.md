# ADR-0009: components carry an embedded operating doc for agents

**Date:** 2026-08-21
**Status:** Accepted

**Scope:** `operating.md`, `embed.go`, `facts.go`, the `docs` and `doctor`
commands, and the shared `internal/agentdoc` and `internal/doctor` packages.
First written as ADR-0009 in the [thismoon](https://github.com/mad01/thismoon)
repo, where it governs every component and where d-man lived from 2026-07 to
2026-12. Decided there after a five-reviewer design panel ran two rounds over
the proposal. This copy keeps the number, so the pointers that came with the
code still resolve, and keeps the parts that govern d-man. Cut: the
fleet-wide rollout plan, the CI list of components that must have a doctor,
and the notes on components in other languages. `internal/agentdoc` and
`internal/doctor` are copies of thismoon's `kit/agentdoc` and `kit/doctor`.

## Context

Coding agents use the platform's tools on machines where the source repo is
not checked out. When a tool misbehaves there, the agent has nothing to
consult. Operating knowledge in `why.md`, `architecture.md` and CLAUDE.md
gotcha sections needs the source tree.

The binary is the only artifact guaranteed present wherever the tool is
used, so the doc has to travel inside it. Embedding also fixes a staleness
problem repo docs cannot: an embedded doc describes the binary it shipped
in, while a repo doc describes HEAD.

Agents do not go looking for docs. Walkthroughs of real failures showed the
surfaces an agent actually reads, in order: the error string in front of it,
the system prompt it already has, and `--help`. An MCP resource was in the
original design and was cut for this reason: agents rarely read resources
unprompted.

## Decision

Each component keeps one `operating.md` beside `why.md` and
`architecture.md`: 50 to 80 lines, written for an agent with no checkout.
It is compiled into the binary with `go:embed`. The shared rendering lives
in `internal/agentdoc`. The surfaces, ranked by how reliably they sit on an
agent's failure path:

1. **Error-string pointers.** Errors that cross the CLI boundary carry a
   suffix naming the next step, formatted by `agentdoc.Hint`:
   `(run '<bin> doctor' to diagnose)`, or a pointer to `<bin> docs` while
   the component has no doctor. Wrapping happens at chokepoints (d-man's is
   `loadRoutes`), not at individual error sites.
2. **`<bin> doctor`.** Executable checks beat prose and rot visibly.
   `internal/doctor` runs the checks and prints them; each component adds
   its own (d-man's are in `internal/cli/doctor.go`).
3. **`<bin> docs`.** Prints the rendered operating doc. Also listed in
   `--help`, which agents do read.
4. **MCP `instructions`.** For a component with an MCP server, a fixed
   skeleton from `agentdoc.Instructions`, three lines, hard-capped, because
   every server injects it into every session whether or not anything
   fails. d-man has no MCP server; the function and its cap come with the
   shared package.

Mechanical facts (the routes file path, whether a doctor exists) render
into the doc and the error hints from the same `agentdoc.Facts` struct,
filled from the component's own constants in `facts.go`. So the checkable
facts cannot drift from the code. Machine overlays (`docs/adr/0006`) mean the
binary cannot know a machine's actual wiring; the doc states defaults and
defers to doctor for live values.

## Consequences

- A component ships four doc files, each answering a different question.
  `why.md` gives the rationale, `architecture.md` the structure for someone
  with the source, `operating.md` how to run and debug it without the
  source, CLAUDE.md how to develop it. Operational gotchas live in
  `operating.md`, with CLAUDE.md keeping a reference line; each fact lives
  in one file.
- `embed_test.go` fails when the embedded doc does not render against
  `Facts()` with no placeholders left. Prose beyond the rendered facts rots
  silently, and no check can catch it; the docs stay short instead.
- The doc's advice must match the binary it ships in. "run doctor first"
  appears only once the component has a doctor, which `agentdoc` gates on a
  `HasDoctor` fact rather than trusting prose to stay consistent.
- The missing-binary case is out of scope. If the binary is not installed,
  every surface here is absent with it; that is a provisioning problem,
  not a docs problem.
