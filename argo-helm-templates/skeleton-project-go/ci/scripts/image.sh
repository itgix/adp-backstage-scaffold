#!/bin/sh
# Builds the image with rootless BuildKit and pushes it as sha-<short commit>.
# Writes image.env with IMAGE_DIGEST, the digest that the later jobs use.
set -eu

: "${COMMIT_SHA:?is not set; it is the full commit SHA}"
: "${IMAGE_PLATFORMS:?is not set; for example linux/amd64,linux/arm64}"
. ci/scripts/registry.sh

tag=sha-$(printf '%.8s' "$COMMIT_SHA")
metadata=$(mktemp)

# RELEASE_VERSION exists only on the default branch, and is empty without a new release.
buildctl-daemonless.sh build \
  --frontend dockerfile.v0 \
  --local context=. \
  --local dockerfile=. \
  --opt "platform=$IMAGE_PLATFORMS" \
  --opt "build-arg:VERSION=${RELEASE_VERSION:-$tag}" \
  --import-cache "type=registry,ref=$IMAGE:buildcache" \
  --export-cache "type=registry,ref=$IMAGE:buildcache,mode=max,image-manifest=true" \
  --output "type=image,name=$IMAGE:$tag,push=true" \
  --metadata-file "$metadata"

digest=$(tr -d '\n' < "$metadata" | sed -n 's/.*"containerimage\.digest": *"\(sha256:[0-9a-f]*\)".*/\1/p')
rm -f "$metadata"
if [ -z "$digest" ]; then
  echo "build-image: BuildKit reported no image digest" >&2
  exit 1
fi
echo "IMAGE_DIGEST=$digest" > image.env
echo "build-image: pushed $IMAGE:$tag@$digest"
