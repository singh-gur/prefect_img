# Registry configuration
REGISTRY := "regv2.gsingh.io/core"
IMAGE_NAME := "prefect_ext"
FULL_IMAGE := REGISTRY + "/" + IMAGE_NAME

# Docker base image
BASE_IMAGE := "prefecthq/prefect:3.6.10-python3.11"

# Extract base image tag (e.g., "3.6.10-python3.11" from "prefecthq/prefect:3.6.10-python3.11")
BASE_TAG := $(echo "{{BASE_IMAGE}}" | cut -d':' -f2)

# Get version tag: use git tag if exists, otherwise short commit hash
VERSION_TAG := if $(git describe --tags 2>/dev/null) != "" {
    $(git describe --tags --abbrev=0 2>/dev/null)
} else {
    $(git rev-parse --short HEAD 2>/dev/null || echo "unknown")
}

# Combined tag: base_image_tag + "_" + version_tag
COMBINED_VERSION_TAG := BASE_TAG + "_" + VERSION_TAG

# Get current git branch
GIT_BRANCH := $(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")

# All tags to apply (version tag uses combined format)
TAGS := [COMBINED_VERSION_TAG, GIT_BRANCH, "latest"]

# Default recipe - show help
default:
    @echo "Available recipes:"
    @echo "  just build          - Build the Docker image"
    @echo "  just push           - Build and push all tags to registry"
    @echo "  just info           - Show current image tags and info"
    @echo "  just version        - Show current version information"

# Show version and tag information
info:
    @echo "Registry: {{REGISTRY}}"
    @echo "Image: {{IMAGE_NAME}}"
    @echo "Base Image: {{BASE_IMAGE}}"
    @echo "Base Tag: {{BASE_TAG}}"
    @echo "Version Tag: {{VERSION_TAG}}"
    @echo "Combined Version Tag: {{COMBINED_VERSION_TAG}}"
    @echo "Git Branch: {{GIT_BRANCH}}"
    @echo "Tags to apply: {{TAGS[@]}}"
    @echo "Full image: {{FULL_IMAGE}}"

# Show version only
version:
    @echo "{{COMBINED_VERSION_TAG}}"

# Build the Docker image with all tags
build:
    #!/usr/bin/env bash
    set -euo pipefail

    TAGS=("{{COMBINED_VERSION_TAG}}" "{{GIT_BRANCH}}" "latest")

    echo "Building image with tags: ${TAGS[*]}"

    for tag in "${TAGS[@]}"; do
        if [ -n "$tag" ] && [ "$tag" != "unknown" ]; then
            echo "Building {{FULL_IMAGE}}:$tag"
            docker build --build-arg PREFECT_BASE_IMAGE="{{BASE_IMAGE}}" -t {{FULL_IMAGE}}:$tag .
        fi
    done

# Push all tags to the registry
push: build
    #!/usr/bin/env bash
    set -euo pipefail

    TAGS=("{{COMBINED_VERSION_TAG}}" "{{GIT_BRANCH}}" "latest")

    echo "Pushing image with tags: ${TAGS[*]}"

    for tag in "${TAGS[@]}"; do
        if [ -n "$tag" ] && [ "$tag" != "unknown" ]; then
            echo "Pushing {{FULL_IMAGE}}:$tag"
            docker push {{FULL_IMAGE}}:$tag
        fi
    done

    echo "Successfully pushed all tags to {{FULL_IMAGE}}"

# Build and push a specific tag
push-tag tag:
    #!/usr/bin/env bash
    set -euo pipefail

    IMAGE_TAG="{{tag}}"

    echo "Building and pushing {{FULL_IMAGE}}:$IMAGE_TAG"
    docker build --build-arg PREFECT_BASE_IMAGE="{{BASE_IMAGE}}" -t {{FULL_IMAGE}}:$IMAGE_TAG .
    docker push {{FULL_IMAGE}}:$IMAGE_TAG

# Clean up local images for this repository
clean:
    #!/usr/bin/env bash
    set -euo pipefail

    TAGS=("{{COMBINED_VERSION_TAG}}" "{{GIT_BRANCH}}" "latest")

    for tag in "${TAGS[@]}"; do
        if [ -n "$tag" ] && [ "$tag" != "unknown" ]; then
            echo "Removing local image {{FULL_IMAGE}}:$tag"
            docker rmi {{FULL_IMAGE}}:$tag 2>/dev/null || true
        fi
    done

# Rebuild from scratch (clean + build)
rebuild: clean build
    @echo "Image rebuilt successfully"
