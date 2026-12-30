#!/bin/bash
# Prints the SDK version of a platform. It is also the image tag.
set -euo pipefail
sed -n 's/^ARG SDK_VERSION=//p' "$(dirname "$0")/${1:?platform}/.devcontainer/Dockerfile"
