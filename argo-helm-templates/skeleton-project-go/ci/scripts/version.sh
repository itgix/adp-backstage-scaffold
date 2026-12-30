#!/bin/sh
# Next version and release notes from the commit messages; the rules are in cliff.toml.
# Writes version.env with RELEASE_VERSION, empty when there is nothing to release.
set -eu

# The git-cliff image has no git command.
if [ -f .git/shallow ]; then
  echo "version: this is a shallow clone; run 'git fetch --unshallow --tags' or set GIT_DEPTH=0" >&2
  exit 1
fi

git-cliff --unreleased --output release-notes.md
if grep -q '[^[:space:]]' release-notes.md; then
  tag=$(git-cliff --bumped-version)
  version=${tag#v}
  echo "version: next release is $version"
else
  version=
  echo "version: no commit since the last release, nothing to release"
fi
echo "RELEASE_VERSION=$version" > version.env
