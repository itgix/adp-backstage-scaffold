# shellcheck shell=sh
# Sourced by the image scripts. Applies the registry defaults, sets IMAGE and logs in.

if [ -z "${IMAGE_REGISTRY:-}" ]; then
  IMAGE_REGISTRY=${CI_REGISTRY:?is not set; enable the container registry of the project or set IMAGE_REGISTRY}
fi
if [ -z "${IMAGE_REPOSITORY:-}" ]; then
  : "${CI_REGISTRY_IMAGE:?is not set; enable the container registry of the project or set IMAGE_REPOSITORY}"
  IMAGE_REPOSITORY=${CI_REGISTRY_IMAGE#*/}
fi
# The job token goes to the git host's own registry only.
if [ -z "${IMAGE_REGISTRY_USER:-}${IMAGE_REGISTRY_PASSWORD:-}" ] && [ "$IMAGE_REGISTRY" = "${CI_REGISTRY:-}" ]; then
  IMAGE_REGISTRY_USER=${CI_REGISTRY_USER:?is not set}
  IMAGE_REGISTRY_PASSWORD=${CI_REGISTRY_PASSWORD:?is not set}
fi
# shellcheck disable=SC2034
IMAGE=$IMAGE_REGISTRY/$IMAGE_REPOSITORY

if [ -z "${IMAGE_REGISTRY_USER:-}${IMAGE_REGISTRY_PASSWORD:-}" ]; then
  echo "registry: IMAGE_REGISTRY_USER and IMAGE_REGISTRY_PASSWORD are not set, using the runner's own access to $IMAGE_REGISTRY"
else
  : "${IMAGE_REGISTRY_USER:?is not set, but IMAGE_REGISTRY_PASSWORD is}"
  : "${IMAGE_REGISTRY_PASSWORD:?is not set, but IMAGE_REGISTRY_USER is}"
  DOCKER_CONFIG=$(mktemp -d)
  export DOCKER_CONFIG
  trap 'rm -rf "$DOCKER_CONFIG"' EXIT
  auth_host=${IMAGE_REGISTRY%%/*}
  if [ "$auth_host" = docker.io ]; then
    auth_host=https://index.docker.io/v1/
  fi
  auth=$(printf '%s:%s' "$IMAGE_REGISTRY_USER" "$IMAGE_REGISTRY_PASSWORD" | base64 | tr -d '\n')
  printf '{"auths":{"%s":{"auth":"%s"}}}\n' "$auth_host" "$auth" > "$DOCKER_CONFIG/config.json"
fi
