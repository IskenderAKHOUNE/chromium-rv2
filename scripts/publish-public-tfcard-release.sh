#!/usr/bin/env bash
set -Eeuo pipefail
IMAGE=${1:-/srv/nas/.rv2-public-image-build/orangepi-rv2-riscv64-desktop.img.zst}
TAG=orangepi-rv2-public-tfcard-v1
EXPECTED_SIZE=1998641565
EXPECTED_SHA=5f0a4960e2307e3d591b99c11154f6512cd058a0bf5eba1b84f6e5bbc2d8111b
command -v gh >/dev/null || { echo 'Install GitHub CLI (gh), then authenticate with gh auth login.' >&2; exit 1; }
gh auth status >/dev/null
[[ $(stat -c %s "$IMAGE") == "$EXPECTED_SIZE" ]]
echo "$EXPECTED_SHA  $IMAGE" | sha256sum -c -
zstd -t "$IMAGE"
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd "$SCRIPT_DIR/.." && pwd)
gh release create "$TAG" "$IMAGE" \
  --repo IskenderAKHOUNE/chromium-rv2 \
  --title 'Orange Pi RV2 generic RISC-V TF-card desktop v1' \
  --notes-file "$REPO_ROOT/docs/PUBLIC_TFCARD_IMAGE.md" \
  --verify-tag
gh release view "$TAG" --repo IskenderAKHOUNE/chromium-rv2 --json url,assets
