# `d-man` recipe

Builds and installs the `d-man` local domain front door from this repo. The
source is the repo root (see the root `CLAUDE.md`).

This recipe is consumed remotely. A machine's ralph config declares a
`[[recipe_sources]]` stanza that points at this repo with the source name
`d-man`, and ralph merges the recipe with the identity `d-man/d-man`:

```toml
[[recipe_sources]]
name = "d-man"
url = "https://github.com/mad01/d-man.git"
ref = "main"
update = true
```

The package `working_dir` names the source cache
(`~/.config/ralph/sources/d-man`), not a dev checkout. The source name must
stay `d-man`, because that path is built from it.

## What this recipe does

- `wave = 0`: builds `~/code/bin/d-man` (platform foundation, before wave-1
  recipes).
- **`hooks.post_apply`**: prints the one-time daemon registration command
  until `/Library/LaunchDaemons/d-man.plist` exists. Registration itself is a
  manual sudo step (`SETUP.md`); it must never run unattended.
- **`hooks.pre_uninstall`**: prints the daemon removal command (also sudo).

## Why no `[packages.d_man.service]` restart stanza

d-man is a **root** daemon (binds `:80`, writes `/etc/hosts`). Bouncing it via
`t-man --daemon restart` would prompt for sudo on every `ralph up`. Instead
`d-man serve` watches its own binary and exits 0 when `make install`
overwrites it; launchd `KeepAlive` relaunches the new build. No restart
command, no sudo (`docs/adr/0035`).

## What depends on it

d-man is a platform foundation (`docs/adr/0006`): recipes in other sources
may carry `depends_on = ["packages.d_man"]`, for example an overlay hook that
runs `d-man profile`. A machine that loads those recipes must load this
source too, or ralph validation fails and names the missing item.

The item key `packages.d_man` is the same one d-man had in earlier homes.
Item keys are global in ralph, so only one source may define it: when a
machine moves to this source, the old recipe goes away in the same
`ralph up`. Ralph state then carries across with no uninstall and reinstall.

## What stays in the consuming repo

Machine-specific wiring is deliberately not here (`docs/adr/0006`):

- the `[[recipe_sources]]` stanza itself (each machine picks its pin)
- **the route set and block lists**: which `.this` names exist on a machine,
  and which hosts each profile blocks, are personal even though the mechanism
  is platform. The overlay either symlinks a `routes.toml` into
  `~/.config/d-man/`, or links `routes.base.toml` + `blocklist.<name>.toml`
  there and generates `routes.toml` with a hook that runs `d-man profile`
- the one-time `sudo t-man --daemon add` registration state (per machine)

## Working with it

```bash
ralph up                         # sync the source, build + install
t-man status d-man               # check the daemon (after one-time SETUP.md registration)
t-man logs d-man
curl -H 'Host: <route>.this' http://localhost/__this/sites.json   # live-filtered site list (webkit ⌘K palette); answered on a configured host only
```

Editing routes needs no ralph run at all: the daemon watches its routes file
(fsnotify) and re-syncs `/etc/hosts` + proxy routes on save.

## See also

- Source and module notes: the root `CLAUDE.md`
- One-time daemon setup: `SETUP.md`
