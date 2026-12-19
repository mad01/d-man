# Security

d-man is a local domain front door for macOS. It writes a managed block into
`/etc/hosts`, listens on loopback ports 80 and 443, and keeps a local
certificate authority that `d-man ca install` adds to the system keychain.
These count as security issues: d-man changing `/etc/hosts` outside its
managed block, or listening on anything but loopback. So does its CA signing a
name the routes file doesn't list, or its CA key becoming readable by another
user. So do serving a file or proxying to a backend the routes file didn't
name, and anything that sends local data off the machine.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting: open the Security tab of this
repository and choose "Report a vulnerability". That keeps the details out of
the public issue list until a fix has shipped.

Include the output of `d-man version -o json` and steps to reproduce.

## What to expect

This is a one-person project. Reports get an acknowledgement within a week.
Fixes ship as a normal release, with a line in `CHANGELOG.md`.

## Supported versions

Only the latest release gets fixes. Releases are tagged `vX.Y.Z`.
