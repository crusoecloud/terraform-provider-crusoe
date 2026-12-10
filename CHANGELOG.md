# Changelog

All customer-visible changes to the Crusoe Cloud Terraform provider. Each
section is generated from the fragments in [`.changelog/`](.changelog/README.md)
when a release is prepared (see [`README.md`](README.md#contributing)); the
sections up to 1.8.0 were written by hand.

Every release is also listed on GitHub:
https://github.com/crusoecloud/terraform-provider-crusoe/releases

<!-- new releases go below this line -->

## v1.9.2 (2026-12-10)

NOTES:

* You can now look up the `CRUSOE_*` environment variables in the provider documentation. The documentation also shows which source the provider uses for credentials, the profile, the API endpoint and the default project when your provider block, your environment and `~/.crusoe/config` disagree. (!369)

## v1.9.1 (2026-11-20)

BUG FIXES:

* The `consent_mode` description on `crusoe_kubernetes_node_pool` now gives the right default: when you leave it out, a new node pool uses `auto`, not `propose`. (!380)

## v1.9.0 (2026-11-10)

FEATURES:

* `crusoe_load_balancer` manages external load balancers: `vpc_id`, `protocol` (`tcp` or `udp`), `listen_ports_and_backends` (each `listen_port` with its `backends` of `ip` and `port`), optional `health_check_options` and the read-only `vip`. (!306)
<!-- site: infrastructure-cloud/networking -->
<!-- title: Manage external load balancers with the Terraform provider -->
* `data.crusoe_load_balancer` lists external load balancers, with the same attributes as the resource plus the `status` of each backend, and takes `location`, `vpc_network_id` and `name` to filter the result. (!307)
<!-- site: none -->

ENHANCEMENTS:

* `crusoe_kubernetes_node_pool` takes an `autoscaling_config` block (`enabled`, `min_node_size`, `max_node_size`) that lets the cluster autoscaler size the node pool within those bounds, on clusters with a supported autoscaler version; the data source reports it. Add `instance_count` to `lifecycle { ignore_changes }` when enabling it, since the autoscaler owns the node count. A node pool whose autoscaling was enabled outside Terraform, with no block in the configuration, is disabled on apply. (!281)
<!-- site: infrastructure-cloud/managed-kubernetes -->
<!-- title: Autoscale Kubernetes node pools with the Terraform provider -->
* `crusoe_registry_repository` rotates the credentials of a pull-through cache in place: `upstream_registry_credentials.username` and `.password` are write-only (never stored in the plan or state; needs Terraform 1.11 or later), and changing the new `credentials_version` sends them again. Changing `upstream_registry.provider`, `upstream_registry.url` or `project_id` now replaces the repository instead of failing. Existing state is upgraded and the stored username and password are dropped from it. (!328)
<!-- site: developer-tools/terraform -->
<!-- title: Rotate pull-through cache credentials in place with Terraform -->

BUG FIXES:

* Creating a `pull-through-cache` repository for a private AWS ECR upstream no longer fails with "inconsistent result after apply". The credentials are required when the repository is created; a repository created without them has to be recreated to add them. (!328)
* Setting `api_endpoint` in the `provider "crusoe" {}` block now actually targets that endpoint. Previously it was silently ignored, and the provider fell back to `CRUSOE_API_ENDPOINT`, the selected profile's `api_endpoint`, or production regardless of what the provider block said. (!357)
<!-- site: developer-tools/terraform -->
<!-- title: Provider block now controls which API endpoint Terraform uses -->
* The provider no longer combines credentials from different sources. It uses the first complete pair it finds, environment variables first, then the configuration profile. A stray `CRUSOE_ACCESS_KEY_ID` or `CRUSOE_SECRET_KEY` variable can no longer pair with the other key from `~/.crusoe/config`. (!343)
* You can now change the public IP type of a `crusoe_compute_instance` attached to an InfiniBand partition; the update no longer fails with a `400` error. (!368)
* You can now move a `crusoe_compute_instance` to another InfiniBand partition in place by changing `transport_partition_id` or `ib_partition_id` in `host_channel_adapters`, instead of the apply failing with "Provider produced inconsistent result after apply". The VM is stopped for the change and started again if it was running, and a plan now rejects setting `ib_partition_id` and `transport_partition_id` to different partitions. See [Managing InfiniBand networking](https://docs.crusoe.ai/networking/infiniband/managing-infiniband-networks/). (!368)
<!-- site: infrastructure-cloud/compute -->
<!-- title: Move a VM to another InfiniBand partition with Terraform -->
* Your VM is now started again if it was running when the backend rejects an in-place resize of a `crusoe_compute_instance`, instead of being left stopped. (!368)
* `crusoe_compute_instance_by_template` now sets `attachment_type` and `mode` for each disk in `disks` after create, and a refresh now updates `disks` from the API. (!354)
* `crusoe_kubernetes_cluster` no longer destroys and recreates the cluster, or fails an apply with "Provider produced inconsistent result after apply", when the API returns `add_ons` in a different order than the configuration: replacement now depends on which add-ons are set, not on their order. A reorder plans as an in-place update instead, so configurations that pinned the `add_ons` order or listed it in `lifecycle { ignore_changes }` to work around this can drop that. (!342)
<!-- site: infrastructure-cloud/managed-kubernetes -->
<!-- title: Reordered Kubernetes add-ons no longer replace the cluster -->
* `crusoe_vpc_firewall_rule` manages `icmp` rules without the `source_ports = ""` workaround: the port fields are optional, a `tcp` or `udp` rule without them matches all ports, and an existing rule switches to `icmp` in place. A plan now rejects ports on an `icmp` rule, `icmp` combined with `tcp` or `udp`, and ports outside 1-65535, such as `0-65535`. (!358)
<!-- site: infrastructure-cloud/networking -->
<!-- title: Manage icmp firewall rules with the Terraform provider -->

NOTES:

* State written by earlier versions of `crusoe_load_balancer`, which managed internal load balancers, cannot be migrated: remove those resources with `terraform state rm` and create them again. (!306)

## 1.8.0

ENHANCEMENTS:

- Added the computed `control_plane_generation` attribute to the `crusoe_kubernetes_cluster` resource and data source, and `node_pool_generation` to the `crusoe_kubernetes_node_pool` resource and data source. Each reports the generation of the control plane or node pool, which changes only when the platform migrates it, and is null when the API does not report one.
- The provider is now also published for Linux on IBM Z (`linux_s390x`).

BUG FIXES:

- Fixed the provider panicking during configuration when the Crusoe API returned an identity response without a user identity. Configuration now continues, and an error about resolving the default project names the user as `unknown`.

## 1.7.2

SECURITY:

- Built the provider with Go 1.27.3, which no longer trusts the compromised eMudhra intermediate certificate authorities (CVE-2026-111943). Earlier releases were built with Go 1.23.8 and, on Linux, could accept forged TLS certificates when the system trust store had not been updated.

UPGRADE NOTES:

- Windows on 32-bit ARM (`windows_arm`) is no longer published: Go 1.26 removed that platform. All other platforms, including `windows_arm64`, are unchanged.

## 1.7.0

ENHANCEMENTS:

- Added `source_port_ranges` and `destination_port_ranges` list attributes to the `crusoe_vpc_firewall_rule` resource, replacing the comma-separated `source_ports` and `destination_ports` strings. Each element is a single port such as `22`, a port range such as `3000-8080`, or `*` for all ports. Empty lists and malformed elements such as `"22,443"` are rejected at plan time.

DEPRECATIONS:

- `crusoe_vpc_firewall_rule`: `source_ports` and `destination_ports` are deprecated in favor of `source_port_ranges` and `destination_port_ranges`. Existing configurations keep working, and existing state reads without a plan diff. Exactly one of `source_ports` or `source_port_ranges` must be set, and exactly one of `destination_ports` or `destination_port_ranges`.

All deprecated attributes remain functional and will be removed in the next major version.

## 1.6.2

BUG FIXES:

- Fixed importing a `crusoe_kubernetes_node_pool` leaving `ssh_key` and `transport_partition_id` null in state, so the next plan diffed the configuration against null and forced replacement on both. The Read now populates them from the API, and a fresh import settles with no further changes. A fresh import of a pool that was never written in Terraform lands on `transport_partition_id`, the non-deprecated name. A node pool API response that omits either field still falls back to the value in state.
- Fixed a plan on an existing `crusoe_kubernetes_node_pool` written against the deprecated `ib_partition_id` flipping the attribute to `transport_partition_id` in state and forcing replacement. The Read maps the API's `transport_partition_id` back onto whichever name the configuration uses, so configurations that still carry the deprecated name keep planning no changes. Setting both names to the same partition now also applies cleanly.

## 1.6.1

BUG FIXES:

- Fixed `crusoe_kubernetes_cluster` planning to destroy and recreate the cluster when `routing_mode` was not set in the configuration and any other attribute changed, such as adding `apiserver_extra_args`. The plan showed `routing_mode` going from the API's value to "known after apply", which forced replacement. An unset `routing_mode` now keeps the value already in state, so these changes update the cluster in place. Changing an explicitly configured `routing_mode` still forces replacement.
- Fixed changing `version` on a `crusoe_kubernetes_cluster` from a bare minor such as `1.35` to a specific patch such as `1.35.9` getting past the check that refuses version changes, even though the cluster cannot be upgraded in place. The plan now fails with "Kubernetes Version Change Not Supported", as it does for any other version change. Rewriting a configured patch version as its bare minor still plans no change.

## 1.6.0

NEW FEATURES:

- Added service account authentication as an alternative to an access keypair. Set `service_account_client_id` and `service_account_client_secret` in the Crusoe config file, under `[default]` or a profile, or via the `CRUSOE_SERVICE_ACCOUNT_CLIENT_ID` and `CRUSOE_SERVICE_ACCOUNT_CLIENT_SECRET` environment variables. The provider obtains and refreshes the OAuth2 access token itself. Configure exactly one method: the provider now fails with a "Missing Crusoe Credentials" error when neither pair is set, an "Incomplete ... Credentials" error naming the missing field when only one field of a pair is set, and a "Conflicting Crusoe Credentials" error when both the keypair and the service account pair are set, rather than silently picking one. `service_account_token_url` and `service_account_audience`, or the matching `CRUSOE_SERVICE_ACCOUNT_TOKEN_URL` and `CRUSOE_SERVICE_ACCOUNT_AUDIENCE` environment variables, point the provider at a non-production token endpoint; most users never need them.

ENHANCEMENTS:

- Added `crusoe_watch_agent_install_mode` to the `crusoe_compute_instance` and `crusoe_compute_instance_by_template` resources. Set it to `native` to install the Crusoe Watch Agent as a systemd service on the VM, or leave it at the default, `docker`, to run the agent in a container. It applies only when `install_crusoe_watch_agent` is true, and changing it forces replacement. Native installation is in development and requires the organization to be enabled for it; where it is not, the agent is installed with Docker, which the provider cannot report because the API does not return the mode. Reach out to support@crusoecloud.com for availability.
- `version` on `crusoe_kubernetes_cluster` now accepts a bare minor version such as `1.35`, and the platform selects the current patch. A configured minor matches any patch the API reports within it, so `version = "1.35"` plans no change when the cluster runs `1.35.8` and later `1.35.9`. Exact patch versions such as `1.35.5` and the image format `1.35.5-cmk.N` keep working as before. The validator now rejects trailing characters it previously let through. Using a bare minor requires platform support; where it is not yet available, the API returns a validation error.

BUG FIXES:

- Fixed changing `nat_gateway_enabled` on an existing `crusoe_vpc_subnet` failing with "Provider produced inconsistent result after apply", where a second apply then succeeded. The plan now shows `nat_gateways` as "known after apply" when `nat_gateway_enabled` changes, and keeps it known on other updates so references to the NAT gateway address stay resolvable. The apply now waits, up to five minutes, for the NAT gateway to be attached or removed before recording state.

## 1.5.0

ENHANCEMENTS:

- Added `consent_mode` and `update_settings` to the `crusoe_kubernetes_node_pool` resource and data source. `consent_mode` sets the node pool's remediation posture: `auto`, `propose`, or `off`. `update_settings.allow_scale_down` lets an update that lowers `instance_count` drain and delete existing nodes; with it off, which is the default, the update records the new target, reports a health issue, and removes nothing. Both settings are supported only on some clusters and are null on node pools where they are not; reach out to support@crusoecloud.com for availability. Newly created node pools default to `propose`, and a node pool that predates the setting starts at `off`.
- Added read-only `health` and `current` to the `crusoe_kubernetes_node_pool` resource and data source. `current` is the number of the pool's nodes that have joined the cluster and passed readiness; `health.issues` lists what is keeping a node pool short of its desired count, each issue carrying a code, a message, a start time, and the affected node IDs. A node pool create that brings up fewer nodes than requested still succeeds, so these are what explain the shortfall — a `postcondition` comparing `current` with `instance_count` will fail an apply that came up short. Both are null on node pools that do not report them.
- The warning shown when `crusoe_kubernetes_node_pool` `instance_count` decreases now describes what will actually happen, and names `update_settings.allow_scale_down` as the setting that changes it. It previously described only the case where nodes are left in place.

BUG FIXES:

- Fixed creating a `crusoe_kubernetes_cluster` failing with "Provider produced inconsistent result after apply: .version". On some clusters the API reports the Kubernetes version without its Crusoe build component — `1.35.5` for a configured `1.35.5-cmk.22` — and the provider read the shorter spelling as a different version. The two spellings are now recognised as the same version, on both `crusoe_kubernetes_cluster` and `crusoe_kubernetes_node_pool`. Two different builds of one release, such as `1.35.5-cmk.22` and `1.35.5-cmk.23`, remain different versions, as does a version carrying a bootstrap tarball suffix compared against a different release.
- Fixed importing a `crusoe_kubernetes_cluster` whose API version uses the shorter spelling failing every later plan with "Kubernetes Version Change Not Supported", naming a version nobody had changed. The first plan after such an import now shows `version` moving to the spelling in your configuration; applying it settles state, and later plans report no changes. A genuine version change is still refused.
- Fixed every update to a `crusoe_kubernetes_node_pool` clearing the SSH key from the node pool's instance template, so nodes created afterwards came up without it. Updates now send the node pool's existing key.
- Fixed a failed node rollout failing an apply whose changes had already been made. `batch_size` and `batch_percentage` start a rollout after the node pool's own update has succeeded, so a rollout that cannot start now warns and says what did and did not happen — the configuration is updated and new nodes use it, while existing nodes keep theirs — instead of reporting the whole apply as failed.
- Fixed `crusoe_kubernetes_cluster` planning an update on a cluster nothing was changing, which showed `dns_name` and `nodepool_ids` as "known after apply" and never converged.

## 1.4.0

ENHANCEMENTS:

- Added `routing_mode` to the `crusoe_kubernetes_cluster` resource and data source. Set it to `native` for VPC-native pod routing, which makes pod IPs directly routable on the cluster's VPC; the default, `overlay`, keeps the existing VXLAN behavior. In native mode, `cluster_cidr` is required and must lie inside the VPC's CIDR without overlapping any subnet — it is reserved for pods on your behalf — and `node_cidr_mask_size` must be set to at least the cluster CIDR's mask. Native routing requires account enablement. `routing_mode` cannot be changed after create.
- `crusoe_transport_partition` now accepts a Terraform `moved` block from `crusoe_ib_partition`. Both resource types manage the same partition, so the move renames `ib_network_id` to `transport_network_id` in state and leaves the partition in place. Terraform does not destroy or recreate the partition. This requires Terraform CLI 1.8 or later. A `crusoe_ib_partition` state at schema version 0 predates `project_id`, so the move rejects it. Run `terraform apply -refresh-only` first to upgrade that state, then apply the `moved` block. On Terraform 1.7 or earlier, use `removed` and `import` blocks instead.
- Added a "Migrating to the transport resources" guide. It covers the partition move and the `ib_*` to `transport_*` attribute renames on `crusoe_compute_instance`, `crusoe_compute_instance_by_template`, `crusoe_instance_template`, and `crusoe_kubernetes_node_pool`.

## 1.3.1

BUG FIXES:

- Fixed renaming the deprecated `ib_partition` / `ib_partition_id` attribute to `transport_partition_id` forcing replacement on `crusoe_instance_template` and `crusoe_kubernetes_node_pool`. The two names address the same partition, so the rename now plans as an update in place. Replacement still happens when the partition itself changes. Setting both names to different partitions is now rejected at plan time. Setting both to the same partition stays valid.
- Fixed `crusoe_instance_template` planning a replacement on every plan when the configuration omits `reservation_id` or `nvlink_domain_id`.
- Fixed deprecation warnings on read-only attributes firing for configurations that never use them. Terraform propagates an attribute deprecation to every reference to the object that contains it, so passing a whole data source item or resource to an output produced a warning with no way to silence it. The notice moved to the attribute description for `ib_network_id` and `ib_partition_id` on the `crusoe_compute_instance` data source, `ib_partition` on the `crusoe_instance_templates` data source, `fqdn` on `crusoe_compute_instance` and `crusoe_compute_instance_by_template`, and `block_size` on the `crusoe_storage_disks` data source. These attributes are still deprecated and will be removed in the next major version. Attributes you set in a configuration keep their deprecation warning.
- Added the missing `transport_partition_id` description on `crusoe_kubernetes_node_pool`.

## 1.3.0

NEW FEATURES:

- Added `crusoe_transport_partition` resource and `crusoe_transport_networks` data source, which cover both InfiniBand and RoCE fabrics and replace the InfiniBand-only `crusoe_ib_partition` resource and `crusoe_ib_networks` data source.

ENHANCEMENTS:

- Added `transport_partition_id` alongside the deprecated InfiniBand partition attributes on `crusoe_compute_instance` (`host_channel_adapters`), `crusoe_compute_instance_by_template` (`host_channel_adapters`), `crusoe_instance_template`, and `crusoe_kubernetes_node_pool`. The `crusoe_compute_instance` data source also exposes `transport_network_id` and `transport_partition_id`.
- Added `sources` and `destinations` list attributes to the `crusoe_vpc_firewall_rule` resource, replacing the single-string `source` and `destination`. Each element sets either a `cidr` or a `resource_id`, so networks, subnets, and VMs can be referenced by ID instead of by CIDR.

DEPRECATIONS:

- The `crusoe_ib_partition` resource and `crusoe_ib_networks` data source are deprecated in favor of `crusoe_transport_partition` and `crusoe_transport_networks`.
- `ib_partition_id` (on `crusoe_compute_instance`, `crusoe_compute_instance_by_template`, and `crusoe_kubernetes_node_pool`) and `ib_partition` (on `crusoe_instance_template`) are deprecated in favor of `transport_partition_id`. On the `crusoe_compute_instance` data source, `ib_network_id` and `ib_partition_id` are deprecated in favor of `transport_network_id` and `transport_partition_id`.
- `crusoe_vpc_firewall_rule`: `source` and `destination` are deprecated in favor of `sources` and `destinations`. Existing configurations keep working — exactly one of `source`/`sources` and one of `destination`/`destinations` must be set — and existing state is migrated automatically without a plan diff.

All deprecated attributes remain functional and will be removed in the next major version.

## 1.2.0

ENHANCEMENTS:

- Added `shared_volume_attachments` to the `crusoe_instance_template` resource and `crusoe_instance_templates` data source, for attaching existing shared disks read-write to every VM created from the template.

## 1.1.1

BUG FIXES:

- Fixed `crusoe_instance_template` failing when disk `size` is in TiB; the configured unit is now preserved.
- Fixed `crusoe_vpc_firewall_rule` rejecting comma-separated CIDR lists in `source` and `destination`.

## 1.1.0

NEW FEATURES:

- Added `crusoe_kubeconfig` data source for reading a Kubernetes cluster's kubeconfig.

ENHANCEMENTS:

- `terraform import` now accepts an optional project ID as `<resource_id>,<project_id>`, so resources in a non-default project can be imported without changing your default project. The plain `<resource_id>` form still works and falls back to the default project.
- `crusoe_compute_instance` instance `type` can now be changed in place for resizes within the same product family (the VM is stopped, resized, and started again if it was running). Changes across product families still replace the instance.
- Schema attribute descriptions are now derived from the Crusoe API spec and surfaced in the registry documentation.
- Upgraded the Terraform Plugin Framework/SDK.

BUG FIXES:

- Fixed list data sources re-ordering their results between reads, which produced spurious diffs; results are now sorted deterministically.
- Fixed data sources silently dropping API-returned values from state by marking API-populated fields `Computed`: `crusoe_instance_templates`, `crusoe_compute_instance` (`disks`), `crusoe_kubernetes_cluster`, and `crusoe_kubernetes_node_pool` (also corrects the node pool `image_id` mapping).
- Fixed drift and perpetual diffs by mapping CRUD state consistently from the API response across `crusoe_compute_instance`, `crusoe_kubernetes_cluster`, `crusoe_kubernetes_node_pool`, `crusoe_load_balancer`, `crusoe_project`, `crusoe_vpc_network`, `crusoe_vpc_subnet`, `crusoe_instance_template`, `crusoe_registry_repository`, `crusoe_storage_s3_key`, `crusoe_ib_partition`, `crusoe_storage_disk`, and `crusoe_vpc_firewall_rule`.
- Fixed `crusoe_load_balancer` health check handling that could panic or drop configured values.
- Preserved the user-configured port/protocol list format on `crusoe_vpc_firewall_rule` across create and update.
- Replaced `panic()` calls in the `crusoe_kubernetes_cluster`, registry repository, and kubeconfig update paths with proper error diagnostics.
- Fixed `crusoe_compute_custom_image` data source to surface API errors clearly.
- Added a nil-response check in HTTP status validation to prevent a potential panic on empty responses.

UPGRADE NOTES:

- `crusoe_instance_template`: disk `type` is now a required field. It was already required by the Crusoe API (a config omitting it previously failed at apply); add `type = "persistent-ssd"` (or `"shared-volume"`) to any disk block that omits it.
- `crusoe_storage_disk`: the `block_size` attribute (resource and data source) is deprecated and will be removed in a future release.

## 1.0.1

ENHANCEMENTS:

- The Crusoe Watch Agent is now installed by default on new VMs (`install_crusoe_watch_agent` defaults to `true`); set it to `false` to opt out. Existing VMs are unaffected.

## 1.0.0

ENHANCEMENTS:

- Updated provider to use Crusoe API v1 (`https://api.cloud.crusoe.ai/v1`). Existing configurations with the legacy endpoint (`api.crusoecloud.com`) will be automatically migrated.

## 0.8.0

ENHANCEMENTS:

- Added `apiserver_extra_args`, `scheduler_extra_args`, and `controller_manager_extra_args` fields to the `crusoe_kubernetes_cluster` resource, allowing custom flags to be passed to kube-apiserver, kube-scheduler, and kube-controller-manager. Changes take effect after a cluster rotation.
- Added the same three fields as computed attributes on the `crusoe_kubernetes_cluster` data source.

## 0.7.0

FEATURES:

- Added `crusoe_storage_s3_bucket` resource for managing S3-compatible storage buckets
- Added `crusoe_storage_s3_buckets` data source for listing S3 buckets
- Added `crusoe_storage_s3_key` resource for managing S3 access keys
- Added `crusoe_storage_s3_keys` data source for listing S3 keys

## 0.6.0

FEATURES:

- Added `profile` and `project` attributes to the provider block for configuring Crusoe CLI profiles and default project

BUG FIXES:

- Made instance template disks optional and fixed empty set handling

## 0.5.46

Re-release of v0.5.45 to fix Terraform registry caching issues.

## 0.5.45

ENHANCEMENTS:

- Consolidated project ID fallback helpers across data sources for improved code consistency

BUG FIXES:

- Fixed disk resource to preserve user's size format (TiB vs GiB) instead of normalizing to GiB
- Fixed potential HTTP response body memory leaks with nil-safe close pattern across all resources

## 0.5.44

ENHANCEMENTS:

- Added support for public and private IP types in Kubernetes clusters and node pools

BUG FIXES:

- N/A

## 0.5.43

ENHANCEMENTS:

- N/A

BUG FIXES:

- **Deprecated:** The `reservation_id` field for VM and instance template resources is now deprecated

## 0.5.42

ENHANCEMENTS:

- Refactored `crusoe_compute_instance_group` resource with new API fields and state upgrade
  - Renamed `instance_template` to `instance_template_id`
  - Added `desired_count` (required), `state`, `created_at`, `updated_at` fields
  - Split `instances` into `active_instance_ids` and `inactive_instance_ids`
  - Removed deprecated `instance_name_prefix` field
  - Added schema v0 → v1 state upgrade for existing users
- Support specifying project ID in config
- Improve handling of storage disk type
- Support NVlink domain for kubernetes nodepools

BUG FIXES:

- N/A

## 0.5.41

ENHANCEMENTS:

- Updated node pool rollout to initiate when batch params are updated
- Removed awaiting on rollout completion
- Copy changes

BUG FIXES:

- Fixed node pool state error when updating

## 0.5.40

ENHANCEMENTS:

- Add support for upgrading node pool version and rolling out changes to existing nodes
- Updated kubernetes example

BUG FIXES:

- N/A

## 0.5.39

ENHANCEMENTS:

- Add NVLink domain support with fix for previous breaking change that forced VM replacement
- Add support for `CRUSOE_PROFILE` environment variable to select config file profiles, matching CLI behavior
- Add semi-automated regression and unit tests for all examples

BUG FIXES:

- Fix config file parsing issue when decoding top-level `profile=` separately from the rest of the config struct
- Add `ImmutableStringModifier` plan modifier for Kubernetes cluster `version` attribute to block in-place version changes with a clear error message instead of silently destroying and recreating clusters
- Make container registry `project_id` attribute computed

## 0.5.38

- Release pipeline fix

## 0.5.37

- Documentation updates

## 0.5.36

ENHANCEMENTS:

- Add NVLink domain support for VMs, instance templates, and VMs created by template

BUG FIXES:

- N/A

## 0.5.35

ENHANCEMENTS:

- Add support for containerd ephemeral storage with configurable NVMe disk usage for Kubernetes node pools

BUG FIXES:

- N/A

## 0.5.34

ENHANCEMENTS:

- Add project ID fallback support for VPC subnet read/delete and VPC network delete operations

BUG FIXES:

- N/A

## 0.5.33

ENHANCEMENTS:

- N/A

BUG FIXES:

- Fixes an issue with setting the `custom_image` field for VM resources

## 0.5.32 (July 15, 2025)

ENHANCEMENTS:

- N/A

BUG FIXES:

- N/A

## 0.5.31 (July 9, 2025)

ENHANCEMENTS:

- N/A

BUG FIXES:

- Fixes an issue with setting the `nat_gateway_enabled` field for VPC subnet resources

## 0.5.30 (June 4, 2025)

ENHANCEMENTS:

- Add support for best effort node pool creation
- Add support for VPC Subnet NAT Gateways

BUG FIXES:

- Fix an issue where the `external_dns_name` field was read-write instead of read-only

## 0.5.29 (May 19, 2025)

ENHANCEMENTS:

- Adds new VM instance attribute: `external_dns_name`
- **Deprecated:** VM instance attribute `fqdn` is now deprecated and will be removed in the next major version. Use `internal_dns_name` instead

BUG FIXES:

- Fixes an issue where state data for disks was being lost during import
- Fixed an issue where the `ib_partition_id` field would be set to null when updating a node pool

## 0.5.28 (April 18, 2025)

ENHANCEMENTS:

- Adds support for kubeconfig resources
- Adds ability to update kubernetes node pool size in place
- Supports importing kubernetes cluster state

BUG FIXES:

- N/A

## 0.5.27 (February 7, 2025)

ENHANCEMENTS:

- Allow fallback project IDs to be used with the VPC network resource

## 0.5.26 (January 30, 2025)

ENHANCEMENTS:

- N/A

BUG FIXES:

- N/A

## 0.5.25 (January 9, 2025)

ENHANCEMENTS:

- Adds CMK node pool version specification.

BUG FIXES:

- Removes deprecated CMK cluster configuration parameter.

## 0.5.24 (December 19, 2025)

ENHANCEMENTS:

- Adds initial support for Crusoe Managed Kubernetes (CMK) clusters and node pools.

## 0.5.23 (December 13, 2024)

ENHANCEMENTS:

- Adds placement policy for instance templates.
- Adds maintenance policy for instances and instance templates.

BUG FIXES:

- Fixes an issue with creating a VM with disks set to an empty list.

## 0.5.22 (October 24, 2024)

BUG FIXES:

- Fixes representation of disks to be order-agnostic.

## 0.5.21 (August 16, 2024)

BUG FIXES:

- Fixes an issue with conversion of disk size from GiB to TiB.

## 0.5.20 (August 13, 2024)

ENHANCEMENTS:

- Upgraded GoReleaser to V2.

## 0.5.19 (July 19, 2024)

ENHANCEMENTS:

- Improved functionality when associating resources with a reservation ID.
- Adds block size specification for disks.

BUG FIXES:

- Implements retry on HTTP errors to fix intermittent failures that occurred when polling for an operation result, causing the local TF state to be out of sync with the created resources.

## 0.5.18 (May 28, 2024)

NEW FEATURES:

- Support associating VMs and instance templates with reservations.

BUG FIXES:

- Handle multiple network interfaces with equal or unspecified subnets.

## 0.5.17 (May 14, 2024)

BUG FIXES:

- Fixes an issue where network interfaces were not saved if they were not specified.

## 0.5.16 (May 13, 2024)

ENHANCEMENTS:

- Support multiple network interfaces when creating a VM.

## 0.5.15 (April 18, 2024)

ENHANCEMENTS:

- Upgraded go version to 1.21.

BUG FIXES:

- Fixes a separate issue with ordering of disks introduced in v0.5.14.

## 0.5.14 (April 15, 2024)

BUG FIXES:

- Fixes ordering of disks attached to VMs.

## 0.5.13 (April 9, 2024)

NEW FEATURES:

- Support for instance templates and creating VMs with an instance template. Please contact [support](mailto:support@crusoecloud.com) to enable this feature for your organization.

ENHANCEMENTS:

- Support state upgrades for disks, VPC networks, VPC subnets, IB partitions and Firewall Rules.
- Update the warning message for setting a default project.

## 0.5.12 (March 15, 2024)

BUG FIXES:

- Fixes an issue with the version update warning.

## 0.5.11 (March 8, 2024)

ENHANCEMENTS:

- Add support for importing firewall rules and IB partitions.
- Provide notification when a new version of the Terraform provider is available.

## 0.5.10 (February 14, 2024)

ENHANCEMENTS:

- Add support for project deletion.

## 0.5.9 (February 7, 2024)

ENHANCEMENTS:

- Adds documentation on the resources and datasources supported by the Crusoe Cloud provider.
- Adds a Makefile rule (`make docs`) to autogenerate documentation based on the provider schemas using the `tfplugindocs` library.

## 0.5.8 (February 6, 2024)

ENHANCEMENTS:

- Automate tagging and releasing a new version of the Terraform provider upon merging of new changes.

## 0.5.7 (February 5, 2024)

ENHANCEMENTS:

- Update Crusoe Cloud API version to ensure FQDN values are not populated from the API.

## 0.5.6 (February 5, 2024)

BUG FIXES:

- If a VM has no disks attached, explicitly set the list of attachments to nil.

ENHANCEMENTS:

- Add support for migrating startup and shutdown scripts from older versions to newer versions.

## 0.5.5 (February 2, 2024)

ENHANCEMENTS:

- Add support for migrating the `tfstate` from older versions of the VM resource to newer versions of the schema with breaking changes.

## 0.5.4 (January 19, 2024)

ENHANCEMENTS:

- Add linting to the pipeline when merging new changes.

## 0.5.3 (January 8, 2024)

NEW FEATURES:

- Support for non-default VPC networks and subnets through new resources and datasources.
- VMs can now optionally be created in a non-default subnet.
  - This is done by specifying a subnet as an object in the network_interfaces
  - `network_interfaces = { subnet = <subnet_id> }`
- Adds support for egress firewall rules.

## 0.5.2 (December 7, 2023)

BUG FIXES:

- Explicitly set the `host_channel_adapters` field to be null for non-IB enabled VMs.

## 0.5.1 (December 6, 2023)

BUG FIXES:

- Fixes an issue with Terraform reporting unexpected host_channel_adapters.

## 0.5.0 (December 5, 2023)

NEW FEATURES:

- Adds support for projects through the projects resource and datasource.
- Changes the version of the Crusoe Cloud API used from `v1alpha4` to `v1alpha5`.
- Adds support for specifying a disk `attachment_type` and `mode` when attaching a disk to a VM.

UPGRADE NOTES:

- Infiniband partitions are no longer specified using the `ib_partition_id` and instead as an object under the `host_channel_adapters` attribute.
  - `host_channel_adapters = { ib_partition_id = <ib_partition_id> }`
- A project ID must be specified when creating resources. This can be specified in two ways:
  - Using the `project_id` top-level attribute of the resource of the resource being created. The project_id can be stored as a local variable, as suggested in the new `project-variable` example.
  - Having a `default_project` specified in the `~/.crusoe/config` file (for example, `default_project=my_cool_project_name`)

## 0.4.2 (October 24, 2023)

ENHANCEMENTS:

- Support updating firewall rules using the firewall rules resource.

## 0.4.1 (October 10, 2023)

ENHANCEMENTS:

- Errors from the Crusoe Cloud API are now unpacked to provide more informative error messages.

## 0.4.0 (September 20, 2023)

NEW FEATURES:

- Add support for static public IPs.

ENHANCEMENTS:

- Requires specifying `location` when creating a VM resource (previously optional).

UPGRADE NOTES:

- The location of the VM should be specified in the `.tf` file.

## 0.3.3 (August 24, 2023)

BUG FIXES:

- Skip validation in the SSH key and Regex validators if the value is still unknown (which is the case for variables before evaluation).

## 0.3.2 (August 22, 2023)

ENHANCEMENTS:

- Adds support for hot-attaching a disk to a VM.
- Does not require VMs to be in the stopped state when attaching disks.

## 0.3.1 (August 18, 2023)

NEW FEATURES:

- Adds support for specifying an image when creating a VM.
- Allow specifying an `image` as a top-level attribute for the VM resource which creates the VM with the specified curated image.

## 0.3.0 (August 7, 2023)

NEW FEATURES:

- Add support for Infiniband (IB) enabled VMs.
- Adds the IB Networks and Partitions datasources which can be used fetch existing network and partitions a user's Crusoe Cloud account.
- Adds the IB Partition datasource which can be used to create new partitions in an existing IB network.
- Allow specifying an `ib_partition_id` as a top-level attribute for the VM resource which creates the IB VM in that partition.

## 0.2.2 (June 15, 2023)

ENHANCEMENTS:

- Add support for `"*"` as a shorthand for specifying all ports for firewall rule sources and destinations.

## 0.2.1 (May 27, 2023)

BUG FIXES:

- Ignore null and unknown values in the storage size validator.

## 0.2.0 (May 27, 2023)

NEW FEATURES:

- Initial release!
