# Releasing

Releases cut themselves on merge to main, with no manual tagging.
[release-please](https://github.com/googleapis/release-please) reads the
conventional commits on main and keeps one release PR open while there are
releasable changes. When that PR merges, it tags `vX.Y.Z` and creates a
GitHub Release. The `artifacts` job in `.github/workflows/release.yml` then
builds, signs and uploads the binary.

## Version bumps

- `fix:` bumps the patch version.
- `feat:` bumps the minor version.
- `feat!:` (or a `BREAKING CHANGE:` footer) bumps the major version.
- `chore:`, `docs:`, `ci:` and the like cut no release.

The current version lives in `.release-please-manifest.json`. release-please
owns it and `CHANGELOG.md`; don't edit either by hand.

Squash is the default merge: the PR title becomes the one commit
release-please reads, so the title carries the type. A rebase merge keeps
each commit, and release-please reads each one.

## The release PR

1. A releasable commit merges to main.
2. release-please opens or updates the release PR. It holds the version bump
   and the new `CHANGELOG.md` entry.
3. The `release-pr-automerge` job turns on auto-merge, so the PR lands once
   `ci-ok` passes. Turning auto-merge off on the PR holds the release until
   the next push to main turns it back on.
4. The merge tags `vX.Y.Z`, creates the GitHub Release, and runs the
   `artifacts` job.

To rebuild the assets of a release that exists, run the `release` workflow
by hand (Actions, release, Run workflow) on main with the tag, e.g.
`v0.11.0`.

## Artifacts

Each release carries:

- `d-man_vX.Y.Z_darwin_arm64.tar.gz`: the binary, built on a macOS arm64
  runner with `-trimpath` and `CGO_ENABLED=0`.
- `checksums.txt`: the sha256 of the tarball.
- `checksums.txt.bundle`: a cosign keyless signature over `checksums.txt`,
  signed with the workflow's GitHub OpenID Connect (OIDC) identity.

The build sets the four `internal/buildinfo` variables the Makefile sets,
with release values:

| Variable | Release build |
|---|---|
| `Version` | `vX.Y.Z-<short sha>` (a local build sets the short sha alone) |
| `Commit` | the full sha the tag points at |
| `Tag` | `vX.Y.Z` |
| `BuildTime` | UTC, RFC 3339 |

`d-man version -o json` prints all four, so a downloaded binary says which
release it came from.

## Verifying a download

```sh
cosign verify-blob \
  --bundle checksums.txt.bundle \
  --certificate-identity 'https://github.com/mad01/d-man/.github/workflows/release.yml@refs/heads/main' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  checksums.txt

shasum -a 256 -c checksums.txt
```

The first command proves this repo's release workflow, run from main,
produced `checksums.txt`. The second proves the tarball matches it.

## Repo settings and secrets

The workflows depend on this repo configuration:

- Auto-merge on: the repo setting "Allow auto-merge" must stay on, or the
  `release-pr-automerge` job fails.
- Squash and rebase merges only: merge commits are off, in the repo
  settings and in the `main` ruleset.
- `ci-ok` is the one required check on `main`. It fails when any CI job
  fails, so the ruleset names it and nothing else.
- Two release secrets in the `release` environment (Settings, Environments):
  `RELEASE_APP_ID` and `RELEASE_APP_PRIVATE_KEY`. The environment runs from
  `main` only, so a workflow on another branch cannot read the key.
  release-please runs on a
  token minted per run from a GitHub App, not on `GITHUB_TOKEN`. The default
  token cannot open PRs without a repo-wide Actions toggle, and PRs it opens
  never run `ci.yml`. The minted token expires within the hour.
- Dependabot security updates on. `.github/dependabot.yml` adds weekly version
  updates, one grouped PR per ecosystem, at least three days after a release.
- Private vulnerability reporting on: `SECURITY.md` sends reports there.

To set up the App (again, if it is ever lost):

1. Create a GitHub App under the account that owns the repo. Turn the
   webhook off and limit it to this account.
2. Give it repository permissions Contents, Pull requests and Issues, all
   read-write. Issues is for release-please's labels.
3. Note the App ID and generate a private key (a `.pem` file).
4. Install the App on this repo only.
5. Store the App ID as `RELEASE_APP_ID` and the whole `.pem`, `BEGIN` and
   `END` lines included, as `RELEASE_APP_PRIVATE_KEY`. Both are secrets of
   the `release` environment, not of the repo.

## Where release-please starts

The history before this repo's first release here came with the code, and
`CHANGELOG.md` already lists it up to 0.10.3. Two settings keep release-please
from drafting a release out of commits that already shipped:

- `.release-please-manifest.json` says the current version is `0.10.3`.
- `bootstrap-sha` in `release-please-config.json` names the last commit of
  that imported history. release-please reads only the commits after it.

`bootstrap-sha` matters only until the first release from this repo exists.
After that, release-please starts from the newest release on main.
