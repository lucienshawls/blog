#!/bin/bash
set -euo pipefail

# ================== Customization Section ==================

# Docker image name for local management
IMAGE_NAME="blog-builder"

# Custom build platform displayed on the blog website
BUILD_PLATFORM="Docker"

# Label key for build fingerprint
FINGERPRINT_LABEL="blog.build-fingerprint"

# ===========================================================

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

cleanup() {
    rmdir "$PROJECT_ROOT/node_modules" 2>/dev/null || true
}

trap cleanup EXIT

HOST_UID="$(id -u)"
HOST_GID="$(id -g)"

# Calculate a fingerprint from build-related files and user IDs
BUILD_FINGERPRINT="$(
    {
        sha256sum \
            "$PROJECT_ROOT/docker/Dockerfile" \
            "$PROJECT_ROOT/package.json" \
            "$PROJECT_ROOT/pnpm-lock.yaml" \
            "$PROJECT_ROOT/pnpm-workspace.yaml"
        printf 'HOST_UID=%s\nHOST_GID=%s\n' "$HOST_UID" "$HOST_GID"
    } | sha256sum | cut -d ' ' -f 1
)"

# Read the fingerprint stored in the existing image
IMAGE_FINGERPRINT="$(
    docker image inspect \
        --format="{{ index .Config.Labels \"$FINGERPRINT_LABEL\" }}" \
        "$IMAGE_NAME" 2>/dev/null || true
)"

# Decide whether to rebuild
if [[ "${1:-}" == "--rebuild" ]] || \
   [[ "$IMAGE_FINGERPRINT" != "$BUILD_FINGERPRINT" ]]; then

    if [[ "${1:-}" == "--rebuild" ]]; then
        echo "Forced rebuild requested."
    else
        echo "Builder image is missing or outdated. Building..."
    fi

    docker build \
        --build-arg HOST_UID="$HOST_UID" \
        --build-arg HOST_GID="$HOST_GID" \
        --build-arg BUILD_FINGERPRINT="$BUILD_FINGERPRINT" \
        -t "$IMAGE_NAME" \
        -f "$PROJECT_ROOT/docker/Dockerfile" \
        "$PROJECT_ROOT"
else
    echo "Builder image is up to date. Skipping docker build."
fi

echo "Using builder image: $IMAGE_NAME (fingerprint: $BUILD_FINGERPRINT)"
echo "Start building the blog website..."

# Run the build container
docker run --rm \
    --user "$HOST_UID:$HOST_GID" \
    -e HOME=/tmp \
    -e FIREFLY_BUILD_PLATFORM="$BUILD_PLATFORM" \
    -v "$PROJECT_ROOT:/app" \
    -v /app/node_modules \
    "$IMAGE_NAME"
