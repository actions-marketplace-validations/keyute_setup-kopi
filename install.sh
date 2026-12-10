#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "::error::$1" >&2
  exit 1
}

case "$RUNNER_OS_NAME" in
  Linux) os=linux ;;
  macOS) os=darwin ;;
  *) fail "kopi has no release for $RUNNER_OS_NAME/$RUNNER_ARCH_NAME" ;;
esac
case "$RUNNER_ARCH_NAME" in
  X64) arch=amd64 ;;
  ARM64) arch=arm64 ;;
  *) fail "kopi has no release for $RUNNER_OS_NAME/$RUNNER_ARCH_NAME" ;;
esac

if [ "$INPUT_VERSION" = latest ]; then
  ver="$(gh release view -R keyute/kopi --json tagName -q .tagName)" || fail "failed to look up the latest kopi release"
else
  ver="$INPUT_VERSION"
fi
ver="${ver#v}"
[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "invalid kopi version '$INPUT_VERSION': expected latest, X.Y.Z or vX.Y.Z"

asset="kopi_${ver}_${os}_${arch}.tar.gz"
tmp="$(mktemp -d "$RUNNER_TEMP/setup-kopi-download.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

gh release download "v$ver" -R keyute/kopi -p "$asset" -p checksums.txt || fail "failed to download kopi v$ver for $os/$arch"
grep " $asset\$" checksums.txt | shasum -a 256 -c - || fail "checksum mismatch for $asset"
gh attestation verify "$asset" -R keyute/kopi --signer-workflow keyute/kopi/.github/workflows/release.yml --source-ref "refs/tags/v$ver" || fail "attestation verification failed for $asset"

dir="$RUNNER_TEMP/setup-kopi/$ver"
mkdir -p "$dir"
tar -xzf "$asset" -C "$dir"

[ "$("$dir/kopi" version | head -n 1)" = "kopi v$ver" ] || fail "installed binary does not report kopi v$ver"
echo "$dir" >> "$GITHUB_PATH"
echo "version=$ver" >> "$GITHUB_OUTPUT"
