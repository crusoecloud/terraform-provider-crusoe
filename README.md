
# Terraform Provider Crusoe

This repo defines the official Terraform Provider for use with [Crusoe Cloud](https://crusoecloud.com/), the world's first carbon-reducing, low-cost GPU cloud platform.

## Getting Started

To get started, first [install Terraform](https://developer.hashicorp.com/terraform/downloads). Then, get an access keypair from https://console.crusoecloud.com/security/tokens and add the following to `~/.crusoe/config`:

Sample Config File:
```toml
[default]
access_key_id="MY_ACCESS_KEY"
secret_key="MY_SECRET_KEY"
default_project="my-project"
```

Then, add the following to the start of your terraform file, for example `main.tf`:

```
terraform {
  required_providers {
    crusoe = {
      source = "registry.terraform.io/crusoecloud/crusoe"
    }
  }
}

locals {
  # replace with path to your SSH key if different
  ssh_key = file("~/.ssh/id_ed25519.pub")
}
```

You can then use Terraform to create instances, disks, and networking rules. To create 10 VMs with 8 80GB A100s, we would add the following block: 

```terraform
# Create 10, 8xA100-80GB VMs
resource "crusoe_compute_instance" "nodes" {
  count = 10
  name = "node-${count.index}"
  type = "a100-80gb.8x"
  ssh_key = local.ssh_key
}
```

For more usage examples, including storage disks, startup scripts, and firewall rules, see the [examples folder](./examples/).

## Profiles
You may specify different profiles to use in your `~/.crusoe/config` file

Example:
```
profile="profile1"

[profile1]
access_key_id="7useLCstekgdYQ8Te2vQxi"
secret_key="coKGIrMJudgAtk3YKMpsB2"
ssh_public_key_file="~/.ssh/id_rsa.pub"
api_endpoint="http://test:80/v1"
default_project="my-project"

[profile2]
access_key_id="CstekgdYQ8Te2vQxi7useL"
secret_key="IrMJudgAtk3YKMpsB2coKG"
default_project="other-project"
```

In the above, we have specified two profiles, where profile1 will be used as the default as we specify on the first line. If a value is not specified in the profile, the default value will be used. For example, profile2 did not specify an api_endpoint, so the default API endpoint to production will be used.

You may set which profile you use with the environment variable `CRUSOE_PROFILE` like `export CRUSOE_PROFILE=profile2`

## Service Account Authentication

As an alternative to an access keypair, you can authenticate as a [service account](https://console.crusoecloud.com) using OAuth2 client credentials. This is often preferable for automation (e.g. CI/CD) since service account credentials can be scoped and rotated independently of a human user's keypair.

Sample Config File:
```toml
[default]
client_id="MY_CLIENT_ID"
client_secret="MY_CLIENT_SECRET"
```

Like `access_key_id`/`secret_key`, these can also be set per-profile, or via the `CRUSOE_CLIENT_ID` and `CRUSOE_CLIENT_SECRET` environment variables (which take precedence over the config file, following the same precedence rules as the API key credentials above).

The provider automatically fetches and refreshes the OAuth2 access token as needed against Crusoe's token endpoint (`https://auth.crusoe.ai/oauth2/token` by default), no manual token management is required. Every token request also carries an `audience` (`https://api.cloud.crusoe.ai` by default), since the API rejects a service-account token whose `aud` claim doesn't match. To point at a different token endpoint or audience (e.g. for a non-production environment), set `token_url`/`audience` in the same profile as `client_id`/`client_secret`, or set `CRUSOE_TOKEN_URL`/`CRUSOE_AUDIENCE` next to `CRUSOE_CLIENT_ID`/`CRUSOE_CLIENT_SECRET`. The provider takes the token endpoint and audience only from the source that supplies the credentials, so `CRUSOE_TOKEN_URL`/`CRUSOE_AUDIENCE` have no effect when the credentials come from a profile. Set the token endpoint and the audience together. If only one of them has a non-default value, the provider fails with an error.

**Configure exactly one authentication method.** You must set either the API key pair (`access_key_id` + `secret_key`) or the service account pair (`client_id` + `client_secret`) not both, and not just one field of a pair:

- If neither pair is fully configured, the provider fails with a "Missing Crusoe Credentials" error.
- If only one field of a pair is set (e.g. `client_id` without `client_secret`), the provider fails with an "Incomplete ... Credentials" error naming the missing field.
- If both pairs are fully configured at the same time, the provider fails with a "Conflicting Crusoe Credentials" error rather than silently preferring one, this avoids accidentally authenticating as the wrong identity.

## Provider Configuration

The provider block supports optional `profile`, `project`, and `api_endpoint` attributes:

```hcl
provider "crusoe" {
  profile      = "production"                      # Optional: profile from ~/.crusoe/config
  project      = "my-project"                      # Optional: project name or UUID
  api_endpoint = "https://api.cloud.crusoe.ai/v1"  # Optional: Crusoe API endpoint
}
```

### Project Precedence

The project used for resources is determined by the following precedence (highest to lowest):

1. `project_id` attribute on individual resource/data source (UUID)
2. `project` argument in provider block (name or UUID)
3. `CRUSOE_DEFAULT_PROJECT` environment variable (name or UUID)
4. `default_project` from selected profile in `~/.crusoe/config`
5. The only project of the user, if the user has exactly one project. The provider shows a "Using Fallback Project" warning. If the user has more than one project, the provider fails and lists them.

### Profile Precedence

The profile used for credentials is determined by:

1. `profile` argument in provider block
2. `CRUSOE_PROFILE` environment variable
3. `profile` key in config file (top-level)
4. `"default"`

### API Endpoint Precedence

The API endpoint is determined by:

1. `api_endpoint` argument in provider block
2. `CRUSOE_API_ENDPOINT` environment variable
3. `api_endpoint` from selected profile in `~/.crusoe/config`
4. `https://api.cloud.crusoe.ai/v1`

### Environment Variables

| Variable | Purpose |
|---|---|
| `CRUSOE_PROFILE` | Profile to load from `~/.crusoe/config`. |
| `CRUSOE_DEFAULT_PROJECT` | Default project, as a name or UUID. |
| `CRUSOE_API_ENDPOINT` | Crusoe API endpoint. |
| `CRUSOE_ACCESS_KEY_ID` | Access key ID of an API key. |
| `CRUSOE_SECRET_KEY` | Secret key of an API key. |
| `CRUSOE_CLIENT_ID` | Client ID of a service account. |
| `CRUSOE_CLIENT_SECRET` | Client secret of a service account. |
| `CRUSOE_TOKEN_URL` | OAuth2 token endpoint for a service account. Defaults to `https://auth.crusoe.ai/oauth2/token`. Used only when the service account credentials come from the environment. |
| `CRUSOE_AUDIENCE` | OAuth2 audience for a service account. Defaults to `https://api.cloud.crusoe.ai`. Used only when the service account credentials come from the environment. |

A complete credential pair in the environment takes precedence over the credentials in the selected profile. The provider never combines one field from the environment with one field from the profile.

Example, for a CI job with no config file:

```bash
export CRUSOE_CLIENT_ID="MY_CLIENT_ID"
export CRUSOE_CLIENT_SECRET="MY_CLIENT_SECRET"
export CRUSOE_DEFAULT_PROJECT="my-project"
terraform plan
```

## Development

To develop the Terraform provider, you'll need a recent version of [golang](https://go.dev/doc/install) installed.

This repository uses `mise.toml` to select Go from `go.mod` and pin `golangci-lint`, `terraform`, and `tfplugindocs`. If you use [mise](https://mise.jdx.dev), run `mise install` to provision them; otherwise install a recent version of [golang](https://go.dev/doc/install) yourself.

Add the following to your `~/.terraformrc`

```
provider_installation {

  dev_overrides {
    "registry.terraform.io/crusoecloud/crusoe" = "$GOPATH/bin/"
  }

  # For all other providers, install them directly from their origin provider
  # registries as normal. If you omit this, Terraform will _only_ use
  # the dev_overrides block, and so no other providers will be available.
  direct {}
}
```

Run `mise install` once to bootstrap the project tools. Go follows `go.mod`;
`mise.toml` pins the linter, Terraform, and documentation helpers. Existing Make
targets delegate to mise, and shared tasks can also be called directly, for example
`mise run go:test:cover` and `mise run go:lint:check`.

GitLab uses the shared Go coverage, race, tidy, and lint jobs. Lint runs in merge
requests and merge trains using the shared policy. Reports use the
shared `junit.xml`, `coverage.*`, and `gl-code-quality-report.json` paths. `make
test-ci BUILDTAGS=...` retains test-tag selection. The signed GitHub release,
Terraform Registry publication, release preparation jobs, and docs notification
workflow continue to use the existing release branch and scripts.
Standalone CI release helpers reuse the shared mise image without tool setup;
release jobs that need Go still extend the shared mise job.

Run `make install` to build a provider and install it into your go-path. Then, you should be able to run `terraform apply` with the provided examples. (Under mise this lands in mise's Go bin, which is where the `$GOPATH/bin/` override above resolves, so the snippet works unchanged.)

Other common commands are: `terraform init` to initialize your working directory, and `terraform plan` to preview changes without applying them. 

Schema attribute descriptions are derived from the `github.com/crusoecloud/client-go` swagger spec (the source of truth). When adding schema fields, generate the text with the `/derive-schema-descriptions` Claude Code skill instead of hand-writing it, then regenerate docs with `make docs`.

## Versioning

A release is a merge into `release`: the GitHub workflow tags it and GoReleaser publishes the provider to the GitHub release, where the Terraform Registry picks it up, then the docs repo drafts the Crusoe Updates entries. The steps are in [`RELEASING.md`](RELEASING.md): run the `prepare_release` job on `main`, which opens the release-prep merge request with the new `CHANGELOG.md` section; merge it; then get the `Release vX.Y.Z` merge request that CI opens into `release` approved and merge it, squash off.

`main` is releasable at all times: anything merged into it can go out in the next release. A change whose backend is not in production yet waits in its merge request; one that only some organizations can reach is merged with the limited-availability marker described under Contributing. A Crusoe Cloud maintainer merges `main` into `release` to publish a version.

### Semantic Versioning

This provider follows semantic versioning (MAJOR.MINOR.PATCH):

- **MAJOR** (1.0.0 → 2.0.0): Breaking changes that require user action
- **MINOR** (0.5.0 → 0.6.0): New features, new resources/data sources, new attributes
- **PATCH** (0.5.42 → 0.5.43): Bug fixes, documentation updates, internal refactoring

Examples:
- New provider attribute → minor bump (0.5.42 → 0.6.0)
- New resource or data source → minor bump
- Bug fix → patch bump
- Breaking schema change → major bump (with UPGRADE NOTES in changelog)

### `versions.env`

The `versions.env` file at the repository root defines the current major and minor version numbers:

```bash
export MAJOR_VERSION=0
export MINOR_VERSION=6
```

This file changes **only for major or minor version bumps**, in the same release-prep commit on `main` that adds the changelog section: `prepare_release` does both when the changelog fragments call for a minor or a major (see [`RELEASING.md`](RELEASING.md)). Never edit it on the `release` branch. Patch versions are counted by the release workflow.

## Contributing

We welcome (and have already had several!) open-source contributions to the Crusoe Cloud Terraform Provider.
Here is the workflow for contributing to the Crusoe Cloud Terraform provider:
1. Make a branch off `main` and open a merge request from your branch into `main`.
2. A Crusoe Cloud maintainer reviews the merge request and merges it into `main` once it can ship: `main` is releasable at all times, so a change that depends on a backend not yet in production waits in the merge request. Every merge request needs an approval from the Client Interfaces squad (CCX-CI), the code owner of the repository (`.gitlab/CODEOWNERS`).
3. Add a changelog fragment to the merge request, `.changelog/<MR>.txt` (see Maintaining Changelog below). CI fails a merge request that needs one and has none.
4. Before a release, a maintainer runs the `prepare_release` job on a `main` pipeline (see [`RELEASING.md`](RELEASING.md)). It renders the fragments merged since the last release into a new section of `CHANGELOG.md`, with the `versions.env` bump for a minor or major release, and opens the release-prep merge request into `main`.
5. When that merge request merges, the `cut_release_candidate` job opens the merge request from `rc/<version>` into `release`. Its review checks the rendered changelog entry by entry; it does not hold features back, since everything on `main` can ship.
6. Once the merge request has been approved and merged by a Crusoe Cloud maintainer, a new Terraform version will be released. Do not squash the commits, as it will cause the `main` and `release` branches to diverge.

### Features behind a server-side flag

The provider has no feature flags of its own: everything in a release is in the schema and in the documentation on the Terraform Registry, for every customer. When the backend enables a feature per organization, the provider says so, in three places:

- the description of the attribute or resource starts with `common.LimitedAvailabilityMessage`, so the Registry documentation says who can use it and what happens otherwise;
- a `common.NewDevelopmentWarning*Modifier` on the attribute warns at plan time, so a customer who sets it without being enrolled learns it there, not from an API error at apply;
- the merge request carries the `skip-changelog` label, and the one that opens the feature to everyone removes the marker and the warning and adds the changelog fragment (see [`.changelog/README.md`](.changelog/README.md), "Changes behind a server-side flag").

`common.DevelopmentMessage` stays for what cannot be enabled on request yet.

## Maintaining Changelog

The Crusoe Cloud changelog follows [Hashicorp's best practices](https://developer.hashicorp.com/terraform/plugin/best-practices/versioning) for versioning and changelog specifications.

`CHANGELOG.md` is generated from fragments: one file per merge request in [`.changelog/`](.changelog/README.md), named `.changelog/<MR>.txt`, with one fenced `release-note:<type>` block per customer-visible change. That README has the types, the format and the product tag that turns an entry into a post on [Crusoe Updates](https://docs.crusoe.ai/updates/). In Claude Code, the `changelog` skill (`/changelog`) drafts the fragment from the branch diff and asks what the diff cannot answer; `make changelog-check FILE=.changelog/<MR>.txt` validates it. CI (`changelog_check`) fails a merge request without a fragment unless it carries the `skip-changelog` label or only touches files no customer can notice.
