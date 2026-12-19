# ADR-0006: Two-layer recipes, hard deps allowed on platform foundations

**Date:** 2026-07-05
**Status:** Accepted, amended 2026-12-19

**Scope:** `recipes/d-man/`, and what a consuming repo adds around it.
First written as ADR-0006 in the [thismoon](https://github.com/mad01/thismoon)
repo, where it governs every recipe and where d-man lived from 2026-07 to
2026-12. This copy keeps the number, so the pointers that came with the code
still resolve, and keeps the parts that govern d-man's recipe. Cut: the
history of t-man's recipe, the profile gates other recipes carried, the
sandbox settings of other services, and the foundations added later
(srtspec) with their exceptions.

## Context

Ralph has no field-level overlay: `recipes_config.overrides` can enable or
disable a recipe, but a consuming machine cannot patch individual fields of a
recipe it pulls from a `[[recipe_sources]]` source. So machine-private
configuration cannot live in a public recipe, and anything that does live
there runs on every machine that points at the source.

Service recipes reference platform foundations such as `packages.t_man` in
`depends_on`. When a foundation's recipe lives in another source, that
dependency names an item key the recipe's own source does not define. Ralph
validation then fails on a machine that loads one source without the other.
The alternative, dropping the dependency and relying on runtime guards such
as `command -v t-man`, keeps recipes standalone but loses first-install
ordering.

## Decision

Recipes split into two layers:

- **Public layer** (`recipes/d-man/` in this repo) carries everything
  portable: the package build and install with a sources-cache
  `working_dir`, and hooks that print the one-time sudo steps.
- **Private layer** (the consuming repo) carries the `[[recipe_sources]]`
  stanza and pin, MCP server registration, host filtering and enables, env
  vars, secrets, and per-machine config overlays. For d-man that is the route set, the block
  lists and the profile switching. It carries them as companion recipes
  that add their own items, never by patching public recipe fields.

Cross-source `depends_on` on **platform foundations** (t-man and d-man) is
allowed and kept. These are prerequisites of the `*.this` platform, not
optional integrations; a machine consuming recipes that need them without
loading them is misconfigured, and validation failing there is the correct
signal. Hooks keep their runtime guards regardless, so a missing foundation
degrades to a printed manual step instead of a broken run.

Cross-source deps on anything that is not a platform foundation stay banned.

## Consequences

- A recipe that needs d-man keeps `packages.d_man` in its `depends_on`.
- New machine-private needs get a companion recipe in the consuming repo, not
  a field in a public recipe. If field-level overlay pressure grows, that is
  a ralph feature request, not a layering exception.

## Amendment (2026-09-08)

The public layer carries no `profiles` at all. Where a recipe runs is a
machine-class decision, so it lives on the consuming side. The consuming
base config sets the defaults with
`[recipes_config.overrides."<source>/<name>"]`. A profile-gated role source
can ship an `overrides.toml` that switches recipes off (or on) for its
machines only. Never add `profiles` to `recipes/d-man/recipe.toml`.

## Amendment (2026-10-25)

Sandbox settings for first-party services moved to a sandbox runtime (srt),
with generic settings beside a service's recipe. d-man stays outside srt: it
is a root LaunchDaemon that rewrites `/etc/hosts` and binds port 80, outside
what a per-user srt sandbox covers. `service-info.yaml` records this as
`access.sandbox: none`.

## Amendment (2026-12-19)

d-man moved out of the thismoon repo into this one, with its recipe. A
machine now loads it as a recipe source named `d-man`, and the recipe's
identity is `d-man/d-man`. The item key stays `packages.d_man`, so recipes
that depend on it need no edit. A recipe in another source that depends on
`packages.d_man`, such as a consuming repo's overlay that runs
`d-man profile`, is a cross-source dependency, which the
platform-foundation exception above allows.
