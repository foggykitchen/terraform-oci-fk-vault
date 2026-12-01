# terraform-oci-fk-vault

This repository contains a reusable Terraform / OpenTofu module and progressive examples for deploying Oracle Cloud Infrastructure (OCI) Vault, KMS keys, and optional Vault secrets in the FoggyKitchen catalog.

It is part of the [FoggyKitchen.com training ecosystem](https://foggykitchen.com/) and is designed to compose cleanly with reusable OCI infrastructure modules such as `terraform-oci-fk-vcn`, `terraform-oci-fk-nsg`, and `terraform-oci-fk-compute`.

---

## Purpose

The goal of this module is to provide a clean, composable, and educational reference implementation for OCI Vault:

- Focused on Vault, KMS key, and secret lifecycle
- Suitable for baseline Vault deployments and workload-integrated secret storage
- Keeps networking, compute, IAM policies, and workload access outside the module boundary

This module intentionally stays focused on the OCI Vault service itself. VCNs, NSGs, compute instances, dynamic groups, IAM policies, and application-level secret retrieval should be composed through dedicated modules or workflow layers.

---

## What the module does

The module creates:

- One OCI Vault
- One or more OCI KMS keys, software-protected by default for cost-conscious labs
- Optional OCI Vault secrets
- Optional cross-region Vault/MEK replication and secret replication configuration
- Optional key auto-rotation settings
- Optional secret rotation, generation, and rule blocks

The module intentionally does not create:

- VCNs, subnets, NSGs, gateways, or private DNS
- Compute instances or application runtimes
- IAM policies or dynamic groups
- Secret consumers
- Terraform state backends

Each of those concerns belongs in its own dedicated module or workflow layer.

---

## Repository Structure

```bash
terraform-oci-fk-vault/
├── examples/
│   ├── 01_basic_vault/
│   ├── 02_vault_with_secret_and_workload/
│   ├── 03_vault_and_mek_replication/
│   ├── 04_secret_replication/
│   └── README.md
├── main.tf
├── inputs.tf
├── outputs.tf
├── versions.tf
├── LICENSE
└── README.md
```

All examples demonstrate incremental OCI Vault patterns, starting from a basic Vault and progressing to workload composition.

Cross-region examples cover Vault/MEK replication and independent secret replication.

---

## Requirements

| Requirement | Version |
|---|---|
| OpenTofu | >= 1.11.0 (tested with 1.11.6) |
| oracle/oci | >= 9.12.1, < 10.0.0 |

### Provider compatibility (since v0.2.0)

OCI provider 6.x, 7.x and 8.x are no longer supported. Upgrade all composed modules together, run `tofu init -upgrade`, and review a plan before applying. Existing module inputs, outputs and resource addresses are preserved.

Every embedded example is covered by a plan-only mocked test. CI uses OpenTofu 1.11.6 and exact OCI 9.12.1. Mocked plans verify configuration and expressions; they do not verify tenancy permissions, regional availability or service limits.

Run the same checks locally with `python3 scripts/oci9_check.py --root .` (or an example path). The helper materializes synthetic IDs in a temporary copy. For unpublished integration branches only, `OCI9_ALLOW_UNRELEASED=1` permits an explicitly logged fallback from the proposed tag to `oci-provider-9`; released tags always take precedence. `--modules-dir /path/to/checkouts` tests local migrated dependencies.

---

## Example Usage

### Basic Vault and KMS key

```hcl
module "vault" {
  source = "git::https://github.com/foggykitchen/terraform-oci-fk-vault.git?ref=main"

  name             = "fk-basic-vault"
  compartment_ocid = var.compartment_ocid

  keys = {
    primary = {
      display_name = "fk-basic-key"
      key_shape = {
        algorithm = "AES"
        length    = 32
      }
    }
  }
}
```

### Vault secret with source-controlled placeholder content

```hcl
module "vault" {
  source = "git::https://github.com/foggykitchen/terraform-oci-fk-vault.git?ref=main"

  name             = "fk-app-vault"
  compartment_ocid = var.compartment_ocid

  secrets = {
    app_config = {
      secret_name = "app-config"
      description = "Demo application configuration."
      metadata = {
        app = "demo"
      }
    }
  }

  secret_contents = {
    app_config = jsonencode({ username = "demo", endpoint = "https://example.invalid" })
  }
}
```

For real credentials, pass `secret_contents` through a sensitive variable source and keep state storage protected.

The examples keep the Vault type at the module default, `DEFAULT`, so labs do not create costly OCI Virtual Private Vaults.
All examples use `SOFTWARE` keys. Examples 03 and 04 explicitly set `DEFAULT` Vaults and `SOFTWARE` keys to preserve the cost-conscious configuration.

---

## Cross-region replication
Set `replica_region` to manage one Vault replica using the source-region provider.
OCI replicates the Vault and its MEKs; their OCIDs are preserved, while endpoints are regional.
Use `vault_replica.crypto_endpoint` for destination cryptographic operations.
The replica is not a separately managed Vault/key module. Removing the setting deletes the replica;
changing the region replaces it. Do not use `create_before_destroy` because OCI permits one destination.

The module checks the service's `is_vault_replicable` flag, allowing supported `DEFAULT` Vaults
as well as `VIRTUAL_PRIVATE`. Older `DEFAULT` Vaults may not qualify. The provider resource's
older documentation mentions private Vaults only; current service documentation and the 9.12.1
resource implementation support capability-based validation. Example 03 was live-tested on
2026-12-01 with DEFAULT Vaults and a SOFTWARE MEK in Frankfurt and Amsterdam using OCI 9.15.0,
including replica creation, destination status checks and cleanup.
See [Oracle Vault replication](https://docs.oracle.com/en-us/iaas/Content/KeyManagement/Tasks/replicatingvaults.htm)
and [example 03](examples/03_vault_and_mek_replication/README.md).

Secret replication is configured separately through `secrets[*].replication_config` (the OCI
provider name, not `replication_policy`). It targets a Vault and symmetric key in each destination;
it does not require Vault/MEK replication. The default service quota is three targets, with higher
quotas requiring an override; the module does not hard-code that quota. See
[the provider contract](https://docs.oracle.com/en-us/iaas/tools/terraform-provider-oci/latest/docs/r/vault_secret.html)
and [example 04](examples/04_secret_replication/README.md).

Example 04 was also live-tested across Frankfurt and Amsterdam: both regional secret bundles
returned identical demo content, and cleanup completed successfully. Replication is asynchronous;
verify destination readiness after apply. Destroy can finish while Vaults, keys and secrets remain
PENDING_DELETION under OCI retention. See the example READMEs for the exact validation scope.

Existing configurations remain single-region when these optional inputs are omitted.

---

## Module Inputs

| Variable | Type | Required | Description |
|----------|------|----------|-------------|
| `name` | `string` | yes | OCI Vault display name |
| `compartment_ocid` | `string` | yes | Compartment OCID |
| `vault_type` | `string` | no | `DEFAULT` or `VIRTUAL_PRIVATE` |
| `vault_time_of_deletion` | `string` | no | Optional RFC3339 Vault deletion timestamp |
| `replica_region` | `string` | no | Vault/MEK destination region; `null` disables replication |
| `keys` | `map(object)` | no | KMS keys to create in the Vault |
| `external_key_ids` | `map(string)` | no | Existing key OCIDs addressable by secret `key_name` |
| `secrets` | `map(object)` | no | Vault secrets to create |
| `secret_contents` | `map(string)` | no | Sensitive secret content keyed by matching `secrets` keys |
| `defined_tags` | `map(string)` | no | Defined tags applied to module resources |
| `freeform_tags` | `map(string)` | no | Freeform tags applied to module resources |

### `keys` object schema

```hcl
keys = map(object({
  display_name = string
  key_shape = object({
    algorithm = optional(string, "AES")
    length    = optional(number, 32)
    curve_id  = optional(string)
  })
  protection_mode          = optional(string, "SOFTWARE")
  is_auto_rotation_enabled = optional(bool, false)
  auto_key_rotation_details = optional(object({
    rotation_interval_in_days = optional(number)
    time_of_schedule_start    = optional(string)
  }))
  time_of_deletion = optional(string)
  defined_tags     = optional(map(string), {})
  freeform_tags    = optional(map(string), {})
}))
```

### `secrets` object schema

```hcl
secrets = map(object({
  secret_name              = string
  description              = optional(string)
  key_name                 = optional(string, "primary")
  key_id                   = optional(string)
  content                  = optional(string)
  content_is_base64        = optional(bool, false)
  content_type             = optional(string, "BASE64")
  content_name             = optional(string)
  stage                    = optional(string, "CURRENT")
  enable_auto_generation   = optional(bool, false)
  metadata                 = optional(map(string), {})
  replication_config         = optional(object({
    is_write_forward_enabled = optional(bool, false)
    replication_targets = list(object({
      target_key_id   = string
      target_region   = string
      target_vault_id = string
    }))
  }))
  rotation_config            = optional(object({ ... }))
  secret_generation_context  = optional(object({ ... }))
  secret_rules               = optional(list(object({ ... })), [])
  defined_tags               = optional(map(string), {})
  freeform_tags              = optional(map(string), {})
}))
```

Prefer `secret_contents` for real values:

```hcl
secrets = {
  app_config = {
    secret_name = "app-config"
  }
}

secret_contents = {
  app_config = var.app_config_value
}
```

---

## Module Outputs

| Name | Description |
|------|-------------|
| `vault_replica` | Destination region, shared Vault/key OCIDs, endpoints and status; null when disabled |
| `vault_id` | OCI Vault OCID |
| `vault_name` | OCI Vault display name |
| `vault_type` | OCI Vault type |
| `management_endpoint` | OCI Vault management endpoint |
| `crypto_endpoint` | OCI Vault crypto endpoint |
| `key_ids` | Map of created KMS key names to OCIDs |
| `keys` | Selected KMS key attributes |
| `secret_ids` | Map of created secret names to OCIDs |
| `secrets` | Selected secret attributes without content |

---

## Examples

See [examples/README.md](examples/README.md) for the progressive lab sequence.

| Example | Title | Key Topics |
|:-------:|:------|:-----------|
| 01 | [Basic Vault](examples/01_basic_vault/README.md) | DEFAULT Vault, SOFTWARE AES key, baseline key management |
| 02 | [Private Vault Access with Secret and Workload](examples/02_vault_with_secret_and_workload/README.md) | Private workload, Service Gateway, secret retrieval, instance-principal IAM |
| 03 | [Vault and MEK Replication](examples/03_vault_and_mek_replication/README.md) | Cross-region Vault/MEK replication, regional endpoints, KMS service IAM |
| 04 | [Secret Replication](examples/04_secret_replication/README.md) | Independent regional Vaults and MEKs, secret replication, resource-principal IAM |

---

## Related technical articles

- [OKE Secret Encryption with OCI Vault: From Terraform Module to Lab and AI Skills](https://foggykitchen.com/2026/08/24/oke-secret-encryption-oci-vault-terraform/)
  — Understand OCI Vault keys, cluster IAM and customer-managed encryption of Kubernetes Secrets at rest.

---

## License

Licensed under the Universal Permissive License (UPL), Version 1.0.
See [LICENSE](LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
