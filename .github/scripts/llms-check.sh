#!/usr/bin/env bash
# llms.txt is the docs index agents and LLM crawlers read. A link to a moved
# file is dead, and the README and operating doc must always be in it.
# Run from the repo root: `make llms` does, locally and in CI.
set -euo pipefail

if [ ! -f llms.txt ]; then
  echo "::error::llms.txt is missing"
  exit 1
fi
# Links into this repo, raw or blob form, as repo-relative paths.
paths=$({ grep -oE 'mad01/d-man/(blob/)?main/[^)#[:space:]]+' llms.txt || true; } \
  | sed -E 's#^mad01/d-man/(blob/)?main/##' | sort -u)
fail=0
for f in README.md operating.md; do
  grep -qxF "$f" <<<"$paths" || { echo "::error file=llms.txt::${f} has no line in llms.txt"; fail=1; }
done
for p in $paths; do
  [ -f "$p" ] || { echo "::error file=llms.txt::llms.txt links to ${p}, which does not exist"; fail=1; }
done
exit "$fail"
