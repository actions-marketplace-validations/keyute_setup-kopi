# setup-kopi

Install the [kopi](https://github.com/keyute/kopi) CLI on a GitHub Actions runner and add it to `PATH`.

## Usage

```yaml
steps:
  - uses: keyute/setup-kopi@v1
  - run: kopi version
```

To install a specific release:

```yaml
- uses: keyute/setup-kopi@v1
  with:
    version: v0.6.0
```

## Inputs

| Input | Description | Default |
| --- | --- | --- |
| `version` | kopi version to install: `latest`, `0.6.0` or `v0.6.0` | `latest` |
| `token` | github.com token used to read kopi's attestations; only raises the API rate limit | `${{ github.token }}` on github.com, empty on GitHub Enterprise Server |

The default is enough; kopi's releases are public.

## Outputs

| Output | Description |
| --- | --- |
| `version` | Installed kopi version, without the `v` prefix |

## Supported runners

Linux and macOS, on x64 and arm64. kopi has no Windows build, so Windows runners fail with an error.

## GitHub Enterprise Server

A plain `uses: keyute/setup-kopi@v1` works on GitHub Enterprise Server and Actions Runner Controller once [GitHub Connect or `actions-sync`](https://docs.github.com/en/enterprise-server/admin/managing-github-actions-for-your-enterprise/managing-access-to-actions-from-githubcom) makes the action available. The runner needs no `gh` and no token.

Runners need outbound access to `github.com`, `api.github.com`, GitHub's release asset downloads (`release-assets.githubusercontent.com`) and the Sigstore TUF roots (`tuf-repo-cdn.sigstore.dev`, `tuf-repo.github.com`).

Without a token, GitHub's API allows 60 installs per hour per egress IP. To raise it, pass a github.com token as `token`.

## What is verified

Before anything is installed, the downloaded archive must match the sha256 in the release's `checksums.txt`, and its build attestation must verify against kopi's release workflow (`keyute/kopi/.github/workflows/release.yml`). Either check failing fails the step.

## Pinning

`@v1` follows the latest `v1.x.y` release. To pin the action itself, use a commit SHA instead:

```yaml
- uses: keyute/setup-kopi@<full commit SHA> # v1.0.0
```
