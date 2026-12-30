#!/bin/sh
# Secret detection in the full git history. Accepted findings go in .gitleaks.toml.
set -eu

shallow=$(git rev-parse --is-shallow-repository)
if [ "$shallow" = "true" ]; then
  echo "secrets: this is a shallow clone; run 'git fetch --unshallow' or set GIT_DEPTH=0" >&2
  exit 1
fi

gitleaks git --no-banner --redact --verbose .
