# ADR-0011: one configuration surface across components

**Date:** 2026-08-29
**Status:** Accepted, amended 2026-12-06 and 2026-12-18

**Scope:** flags, environment variables and files in `internal/cli`, the
proxy's cross-origin rules in `internal/proxy` and `internal/settings`, the
root daemon's files in `internal/atomicfile`, `internal/tlsca`,
`internal/settings`, `internal/profile` and `internal/blockpage`, and the
shared `internal/confdir`, `internal/httpserve` and `internal/notify`
packages. First written as ADR-0011 in the
[thismoon](https://github.com/mad01/thismoon) repo, where it governs every
component and where d-man lived from 2026-07 to 2026-12. Decided there after
an inventory of every flag, environment variable and config file in that
repo. This copy keeps the number, so the pointers that came with the code
still resolve, and keeps the rules that govern d-man and the packages it
copied. Cut: service ports, MCP servers, API keys, and the rules and
deviations of other components. `internal/confdir`, `internal/httpserve` and
`internal/notify` are copies of thismoon's `kit/confdir`, `kit/httpserve`
and `kit/notify`.

## Context

The components of the `*.this` platform grew their configuration
independently, and an inventory found the drift that predicts. Some honored
`XDG_CONFIG_HOME` while most hardcoded `~/.config`. A config file was
relocatable by flag in some components, by environment variable in others,
and not at all in a few. `expandTilde` existed in thirteen copies, and two
of them fell back to a cwd-relative path when the home directory could not
be resolved. That is how a tool running under a stripped environment wrote a
`.config/` tree into whatever directory it happened to start in.

None of this was decided, so every new component picked from the spread it
found. This record is the missing rule.

Not every difference is drift. The parse-failure posture in particular is
deliberate and stays per component.

## Decision

**Precedence.** Flag, then environment variable, then config file, then
compiled default. A value that is set but unparseable warns once on stderr
and falls back.

**Config location.** Every component with a config file accepts both
`--config` and `<NAME>_CONFIG` to relocate it (for d-man, `DMAN_CONFIG`).
Paths resolve through `internal/confdir`, which honors `XDG_CONFIG_HOME` when
it holds an absolute path and uses `~/.config/<component>` otherwise. A home
directory that cannot be resolved is an error. A relative path is never a
fallback.

**Directory kinds.** Config, cache and state are separate. Nothing but
configuration belongs under `~/.config/<tool>`. State honors
`XDG_STATE_HOME` and falls back to `~/.local/state/<component>`.
`confdir.StateDir` takes a legacy directory plus a probe (an artifact only
the component itself writes) and prefers the legacy directory when that
probe is present. The probe is not optional detail: provisioning creates
config directories on every machine (a config symlink under
`~/.config/<tool>`), so a bare directory test reads as "state lives here"
on machines that have none and pins the whole fleet to the legacy path
forever. d-man's own files are an exception, below.

**Parse failure.** The posture is a per-component choice about what the
component is for, made once and written down in its `config.md`. A service
may degrade to defaults and then must say so on stderr, or refuse to start.
Succeeding quietly on a config nobody can parse is the one outcome ruled
out. d-man's serve logs a bad routes edit and keeps the last good routes.

**Defaults are constants.** Every user-facing default is a `facts.go`
constant.

**Binding.** HTTP services bind loopback explicitly. Where a service needs
CORS, the allowed origins are an allowlist of loopback and `*.this`
origins, never `*`.

**Sharing.** Mechanical config code that would otherwise be copied per
component goes through shared packages: directory resolution and tilde
expansion in `internal/confdir`, the events archive client in
`internal/notify`. Parse-failure semantics stay per component.

## Consequences

- Honoring XDG moves where a fresh install puts files. A component with an
  older location keeps it through a legacy directory and its probe, so the
  move is not a data-loss event.
- The config file format stays undecided across components. A new config
  file should match its neighbours rather than start a third convention.

## Amendment (2026-12-06)

Recorded from the code on 2026-12-06; the rule is older.

**Cross-site requests.** Binding loopback keeps other machines out. It does
not keep out a page open in the user's browser, which can send requests to
loopback, and these services authenticate no request. So a local HTTP
service refuses a request that a page not on this machine could have made.
For d-man:

- d-man takes a PATCH to its settings document only with an `Origin` equal
  to the request's own scheme and host. Everywhere else, a request with no
  `Origin` (curl, a CLI, a doctor check) passes.
- Leaving out CORS headers is not enough. A browser still sends a simple
  request (a form post, a text/plain fetch) and only hides the answer, and
  the route may act before it answers.
- The `Host` is never trusted on its own. A DNS name an attacker controls
  can resolve to 127.0.0.1 (DNS rebinding), and an `Origin` on that name
  then matches the `Host`. d-man compares the two for its settings PATCH
  only after the `Host` has matched a configured route: a rebound name gets
  a 502 before any path d-man answers itself.

**No `Access-Control-Allow-Origin: *`.** d-man's proxy once sent it and
moved to an allowlist on 2026-08-29. d-man reflects an allowed `Origin` back
with `Vary: Origin` on its site list only, and its settings document sends
no `Access-Control-*` header at all. `*` let any page the user was browsing
read the list of this machine's local services.

**The root daemon's files.** d-man's daemon runs as root under launchd. A
leading `~` there means root's home (`/var/root`), not the user's, and no
routes live there. The daemon is registered with a `--config` that names the
user's routes file, so that file's directory is the one user path it holds.
d-man keeps three rules for it:

- serve keeps its UI settings file, `ui-settings.json`, beside the routes
  file unless `--settings-file` moves it. serve writes this file, but it
  does not go under `XDG_STATE_HOME` as the Directory kinds rule asks.
- `d-man profile` runs as the user. It rewrites a leading `~/` in
  `games_dir` to that user's home before it writes the routes file the
  daemon reads.
- With no `--config` and no `DMAN_CONFIG`, the per-user routes file
  resolves under root's home and is not there. Then `/etc/d-man/routes.toml`
  is used when it exists. A daemon whose plist passes no `--config`, such as
  the one brew services writes, needs this.

The fallback came in on 2026-07-15, the `games_dir` rewrite on 2026-10-21
and the settings file on 2026-11-13. For every part of this amendment, the
alternatives were not recorded.

## Amendment (2026-12-18)

**One guard for the loopback API services.** Some services behind d-man
serve JSON that a page could read, and routes it could drive. They use the
`Host` as an allowlist: before any route, a `Host` other than `localhost`,
`127.0.0.1` or `[::1]` with the port the request came in on is a 403. Then
Go's cross-origin protection refuses a request from another origin that
changes state. The check is `LocalOnly` in `internal/httpserve`. d-man's
proxy sends the backend's address as the `Host`, so those services keep
working behind their `.this` names; that is a rule for the proxy here.

**The root daemon writes into the user's directory through a handle.** The
routes file's directory, where serve keeps the settings file and the CA, is
the user's, so the user can swap any name in it between two of root's
steps. A swap between closing a temp file and setting its mode by name
pointed a root `chmod` at any file the user chose. So serve writes there
only through a handle on the directory: a new file is created with
`O_EXCL`, gets its mode on the open descriptor and is renamed within the
directory, never through `os.Chmod`, `os.WriteFile` or `os.MkdirAll` by
name. The CA directory may not be a symlink out of its parent, and a CA
file that is not a regular file is an error. serve reads the settings file
through the same handle, and only when it is a regular file with one link,
owned by root or by the folder's owner: a hard link the user made to a file
only root may read is not read. The files stay where the root daemon's
files rule puts them.

**The block page serves the user's own games only.** serve reads
`games_dir` as root and hands each game to any loopback client that asks
on a blocked host. The user picks `games_dir` in the routes file. So an
open by path would let the user read any file root can, through a link in
the folder or by naming a root-only folder. serve lists and reads the
folder only through a handle on it. It serves or lists an entry only when
the entry is a regular file (a symlink is not) with no second hard link,
and the user who owns the folder owns the file too. Unlike the settings
file, a game root owns is never served, and a folder root owns serves
nothing.

`games_dir` may lead through links. The folder judged is the one the
handle is open on, so a link to a root-only folder exposes nothing and a
link to the user's own folder works. The rule trusts the folder's owner,
so it does not stop a `games_dir` that names a folder of another user who
is not root.

**Root creates only where the folder's owner controls the way to it.** The
user can also point the whole directory, or a parent of it, at a folder only
root may write, before serve opens it. Who controls a folder or link on the
path is whoever can change the folder that holds it: that folder's owner,
plus anyone its group or other write bits let in. The entry's own owner
counts for nothing, since a user can hard-link a link root owns into their
own folder. So, running as root, d-man creates a file or folder in a
directory only when no folder on the path, nor the directory itself, lets
others change what it holds (a sticky folder lets them change only their
own folders). Then it creates one only when the directory's owner is the
one user who controls the path to it, when only root controls the path, or
when the directory is root's own and no user can change a link on the way.
A pointed path then gains the user nothing they could not do alone. The
check walks the path through folder handles from `/`, reading each name in
the folder it holds open. Its verdict counts only for the folder serve's own
handle is open on, so a link swapped during the check cannot split the
folder judged from the folder written. A CA that is all there loads wherever
it is, so the check never stops a working setup from starting.

Two alternatives were weighed for the second rule. A short-lived child
running as the folder's owner would make that user own the CA key. A
check against the routes file's owner would refuse a root-owned `--ca-dir`
and a `ca install` run before the routes file exists.
