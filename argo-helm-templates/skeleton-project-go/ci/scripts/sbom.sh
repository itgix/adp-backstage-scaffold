#!/bin/sh
# Writes a CycloneDX SBOM of the pushed image for each architecture.
set -eu

: "${IMAGE_DIGEST:?is not set; the build-image job writes it to image.env}"
: "${IMAGE_PLATFORMS:?is not set; for example linux/amd64,linux/arm64}"
. ci/scripts/registry.sh

mkdir -p reports
for platform in $(echo "$IMAGE_PLATFORMS" | tr ',' ' '); do
  sbom=reports/sbom-$(echo "$platform" | tr '/' '-').cdx.json
  trivy image --quiet --image-src remote --platform "$platform" \
    --format cyclonedx --output "$sbom" "$IMAGE@$IMAGE_DIGEST"
  echo "sbom: wrote $sbom"
done
