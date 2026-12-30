#!/bin/sh
# Scans the pushed image by digest, once per architecture. Fails on a HIGH or CRITICAL
# vulnerability that has a fix. Accepted findings go in .trivyignore.
set -eu

: "${IMAGE_DIGEST:?is not set; the build-image job writes it to image.env}"
: "${IMAGE_PLATFORMS:?is not set; for example linux/amd64,linux/arm64}"
. ci/scripts/registry.sh

mkdir -p reports
failed=
for platform in $(echo "$IMAGE_PLATFORMS" | tr ',' ' '); do
  report=reports/trivy-image-$(echo "$platform" | tr '/' '-').json
  trivy image --quiet --image-src remote --platform "$platform" --scanners vuln \
    --severity HIGH,CRITICAL --ignore-unfixed \
    --format json --output "$report" "$IMAGE@$IMAGE_DIGEST"
  if trivy convert --quiet --format table --exit-code 1 "$report"; then
    echo "scan-image: no findings for $platform"
  else
    failed="$failed $platform"
  fi
done
if [ -n "$failed" ]; then
  echo "scan-image: findings for$failed" >&2
  exit 1
fi
