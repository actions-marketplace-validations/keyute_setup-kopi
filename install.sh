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
  ver="$(curl -fsSL --retry 3 -o /dev/null -w '%{url_effective}' https://github.com/keyute/kopi/releases/latest)" || fail "failed to look up the latest kopi release"
  ver="${ver##*/}"
else
  ver="$INPUT_VERSION"
fi
ver="${ver#v}"
[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "invalid kopi version '$INPUT_VERSION': expected latest, X.Y.Z or vX.Y.Z"

asset="kopi_${ver}_${os}_${arch}.tar.gz"
tmp="$(mktemp -d "$RUNNER_TEMP/setup-kopi-download.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

# The runner may have no gh (ARC's image), so a pinned one is the verifier. Bump by
# hand: Dependabot does not track these. The sha256 values come from gh's checksums file.
gh_ver=2.106.1
case "$os/$arch" in
  linux/amd64) gh_pkg="linux_amd64.tar.gz" gh_sha=1bbab1a7006c882dcfb729ea48dd592958b0a681b38da26692018f941955266d ;;
  linux/arm64) gh_pkg="linux_arm64.tar.gz" gh_sha=b661012cb007e5bb27ddc95946c1a4280d266f93af0c99cae7623b7480b72024 ;;
  darwin/amd64) gh_pkg="macOS_amd64.zip" gh_sha=58e9120d5a62718d5e9f467478e58177fe27a5764c421181742bcd10d961a5ba ;;
  darwin/arm64) gh_pkg="macOS_arm64.zip" gh_sha=629e8b6ea3d0e915091e65ef6477515c839885eba7c188383dc8773702c746d1 ;;
esac
gh_asset="gh_${gh_ver}_${gh_pkg}"
curl -fsSL --retry 3 -O "https://github.com/cli/cli/releases/download/v$gh_ver/$gh_asset" || fail "failed to download gh v$gh_ver"
echo "$gh_sha  $gh_asset" | shasum -a 256 -c - || fail "checksum mismatch for $gh_asset"
if [ "$os" = linux ]; then
  tar -xzf "$gh_asset" --strip-components=2 "${gh_asset%.tar.gz}/bin/gh"
else
  unzip -q -j "$gh_asset" "${gh_asset%.zip}/bin/gh"
fi
gh="$tmp/gh"

release="https://github.com/keyute/kopi/releases/download/v$ver"
curl -fsSL --retry 3 --fail-early -O "$release/$asset" -O "$release/checksums.txt" || fail "failed to download kopi v$ver for $os/$arch"
line="$(grep " $asset\$" checksums.txt)" || fail "no checksum for $asset"
echo "$line" | shasum -a 256 -c - || fail "checksum mismatch for $asset"

# The attestations API works without a token; a token only raises the rate limit.
# The header comes from stdin so the token stays out of argv.
curl -fsSL --retry 3 ${INPUT_TOKEN:+-H @-} "https://api.github.com/repos/keyute/kopi/attestations/sha256:${line%% *}" <<< "Authorization: Bearer $INPUT_TOKEN" | jq -c '.attestations[].bundle' > bundle.jsonl || fail "failed to fetch the attestation for $asset"
env -u GH_TOKEN -u GITHUB_TOKEN "$gh" attestation verify "$asset" -R keyute/kopi --hostname github.com --bundle bundle.jsonl --signer-workflow keyute/kopi/.github/workflows/release.yml --source-ref "refs/tags/v$ver" || fail "attestation verification failed for $asset"

dir="$RUNNER_TEMP/setup-kopi/$ver"
mkdir -p "$dir"
tar -xzf "$asset" -C "$dir"

[ "$("$dir/kopi" version | head -n 1)" = "kopi v$ver" ] || fail "installed binary does not report kopi v$ver"
echo "$dir" >> "$GITHUB_PATH"
echo "version=$ver" >> "$GITHUB_OUTPUT"
