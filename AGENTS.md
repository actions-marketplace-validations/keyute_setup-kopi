# setup-kopi guidelines

A composite GitHub Action that installs [kopi](https://github.com/keyute/kopi). `README.md` says what it does for a user; this file holds rules that neither the code nor the README show.

## Workflow

- Never commit, tag or push.
- `install.sh` must pass `shellcheck`; workflows must pass `actionlint`.

## Rules

- Action inputs and `${{ }}` values reach scripts only through `env:`, never inside `run:`.
- Every third-party action is pinned to a commit SHA with a `# vX.Y.Z` comment; Dependabot keeps them current.
- `install.sh` must not run a kopi archive that failed the sha256 or attestation check.
- The bootstrap `gh` version and its sha256 values in `install.sh` are not tracked by Dependabot; bump them by hand from the cli/cli release's checksums file.
- kopi ships no Windows build; do not add a Windows path.

## Release

- The maintainer pushes a `vX.Y.Z` tag. `release.yml` creates the (immutable) release and force-moves the major tag (`v1`), which has no release of its own.
- The `Tags` ruleset covers `v*.*.*` only, so the major tag stays movable.
