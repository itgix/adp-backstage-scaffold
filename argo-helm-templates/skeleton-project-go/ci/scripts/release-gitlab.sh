#!/bin/sh
# Adds the version tag to the scanned image, then creates the GitLab release and its git tag.
# The git tag comes last, so it exists only when the image does.
set -eu

if [ -z "${RELEASE_VERSION+set}" ]; then
  echo "release: RELEASE_VERSION is not set; the version job writes it to version.env" >&2
  exit 1
fi
if [ -z "$RELEASE_VERSION" ]; then
  echo "release: nothing to release"
  exit 0
fi
: "${APP_NAME:?is not set}"
: "${COMMIT_SHA:?is not set; it is the full commit SHA}"
: "${IMAGE_DIGEST:?is not set; the build-image job writes it to image.env}"
: "${CI_API_V4_URL:?is not set}"
: "${CI_PROJECT_ID:?is not set}"
: "${CI_JOB_TOKEN:?is not set}"
. ci/scripts/registry.sh
. ci/versions.env

releases=$CI_API_V4_URL/projects/$CI_PROJECT_ID/releases
tag=v$RELEASE_VERSION

# The token goes through stdin, so it is not on the command line.
api() {
  printf 'header = "JOB-TOKEN: %s"\n' "$CI_JOB_TOKEN" | curl --config - --silent --show-error "$@"
}

# Another pipeline may have released this version since the version job ran.
status=$(api --output /dev/null --write-out '%{http_code}' "$releases/$tag")
case $status in
  404) ;;
  200)
    echo "release: $tag already exists; run a new pipeline on the default branch" >&2
    exit 1
    ;;
  *)
    echo "release: looking up $tag failed with HTTP $status" >&2
    exit 1
    ;;
esac

go run "github.com/google/go-containerregistry/cmd/crane@$CRANE_VERSION" tag "$IMAGE@$IMAGE_DIGEST" "$RELEASE_VERSION"
echo "release: tagged $IMAGE:$RELEASE_VERSION@$IMAGE_DIGEST"

api --fail-with-body --output /dev/null \
  --data-urlencode "tag_name=$tag" \
  --data-urlencode "ref=$COMMIT_SHA" \
  --data-urlencode "name=$APP_NAME $RELEASE_VERSION" \
  --data-urlencode "description@release-notes.md" \
  "$releases"
echo "release: created $tag"
