# Example 04: OCI Secret Replication

Creates two independent `DEFAULT` Vaults and AES-256 software keys, using `oci` for the source
and `oci.replica` for the destination. The source secret references destination module outputs,
which orders target Vault/key creation before the secret. No Vault replica is needed.
Both module calls explicitly set `vault_type = "DEFAULT"` and `protection_mode = "SOFTWARE"`.
Dedicated Virtual Private Vaults and HSM-protected keys are not used; secret storage and
other service usage may still incur charges.

The field sometimes described as a secret replication policy is named `replication_config`
in OCI provider 9.12.1. The example sets `replication_targets` and disables write forwarding.
Each target requires a region, Vault OCID and symmetric key OCID from that Vault. The service
default is at most three targets unless an override is granted.

Supply content through `TF_VAR_app_config_value` using your runtime secret injection mechanism.
There is no default password. Sensitive content still persists in Terraform/OpenTofu state.
The source secret ID is output. OCI preserves secret and version OCIDs in the replica;
use the destination region when retrieving the replica. Check the source secret work request
to confirm replication completed.

---

## Architecture Overview

<img src="04_secret_replication_architecture.jpg" width="900"/>

This deployment creates:

- Two independent `DEFAULT` Vaults: `fk-secret-source` and `fk-secret-destination`.
- One AES-256 `SOFTWARE` MEK in each Vault.
- The source secret `fk-replicated-app-config` and its cross-region replica, encrypted with the destination MEK.
- The Dynamic Group `fk_secret_replication_dg` and IAM policy `fk_secret_replication_policy`, granting access to the destination Vault and key.

Only the secret is replicated; the Vaults and MEKs remain independent. The diagram labels
the keys `fk-source-MEK` and `fk-destination-MEK`; their configured display names are
`fk-secret-source-key` and `fk-secret-destination-key`, respectively.

---

## Deployment Steps

Supply the usual OCI API-key authentication variables (`tenancy_ocid`, `user_ocid`,
`fingerprint`, `private_key_path`), `compartment_ocid`, `region` and `replica_region`.
For example use `eu-frankfurt-1` and `eu-amsterdam-1`; both regions must be subscribed
and belong to the same realm. The deploying principal must be allowed to create the IAM resources.

```bash
tofu init
tofu plan
# Review costs and planned resources before applying.
tofu apply
```

---

## Runtime Notes

### IAM Authorization

The example composes `terraform-oci-fk-policy` v0.2.0 to authorize the source secret's resource principal:

- The deploying principal needs `manage secrets`, `use keys` and `use vaults`, including
  `SECRET_REPLICATE_CONFIGURE`, plus permissions to create the example's Vaults and keys.
- `fk_secret_replication_dg` matches `vaultsecret` resources in the selected compartment.
- `fk_secret_replication_policy` grants that dynamic group `use vaults` and `use keys`,
  scoped to the destination Vault/key OCIDs and compartment. It references the dynamic-group
  OCID, so the group is created before the policy. No defined tags are configured; deployments
  using defined tags must also provide the required tag-namespace access.

Follow [Oracle's secret replication IAM guidance](https://docs.oracle.com/en-us/iaas/Content/secret-management/Concepts/secret-replication.htm).
IAM is created at example level; the reusable Vault module remains independent of IAM.
Use the tenancy home region as `region` for IAM writes (Frankfurt in this lab).
The source module depends on the policy, which depends on the destination Vault/key.
Resource dependencies order creation and cleanup, but do not prove IAM propagation.
Wait for the secret's replication work request and verify the replica in Amsterdam before
considering the deployment complete.

### Replication Verification

These examples reference the local module (`../..`) so they exercise this checkout.
The updated example passed mocked validation with OCI 9.12.1. A live deployment on
2026-12-01 used OCI 9.15.0, Frankfurt as source and Amsterdam as destination, creating
seven managed resources. The asynchronous `ReplicateSecret:eu-amsterdam-1:CREATE` work
request completed with SUCCEEDED. API reads confirmed ACTIVE secrets in both regions,
`isReplica = false` in Frankfurt and `isReplica = true` in Amsterdam. The replica uses
the destination Vault and its independent SOFTWARE key.

Retrieving secret bundle version 1 from both regions confirmed identical content matching
the non-sensitive demo fixture, without printing that content. `tofu apply` completed before
the replica was readable: wait for the work request and verify the destination explicitly.
Updates and write forwarding have not been live-tested in this example.
Protect state and plans, and account for OCI scheduled-deletion retention during cleanup.

---

## OCI Console And Runtime Verification

The screenshots show Frankfurt (`eu-frankfurt-1`) as source and Amsterdam
(`eu-amsterdam-1`) as destination. Verify the asynchronous replication work request
and destination secret before considering deployment complete.

### Source Vault Status

<img src="04_secret_replication_source_vault_status.jpg" width="900"/>

Verify that `fk-secret-source` is Active in Frankfurt and is a DEFAULT Vault (Virtual Private: No).

### Source Master Encryption Key Status

<img src="04_secret_replication_source_mek_status.jpg" width="900"/>

Verify that `fk-secret-source-key` is Enabled and uses SOFTWARE protection with AES-256.

### Source Secret Status

<img src="04_secret_replication_source_secret_status.jpg" width="900"/>

Verify that `fk-replicated-app-config` is Active in the source Vault.

### Source Secret Details

<img src="04_secret_replication_source_secret_details.jpg" width="900"/>

Verify the source Vault and encryption key references, and confirm that cross-region replication is enabled.

### Source Secret Replica Details

<img src="04_secret_replication_source_secret_replica_details.jpg" width="900"/>

Verify that the target region is Amsterdam and the target references the destination Vault and its independent MEK.

### Destination Vault Status

<img src="04_secret_replication_destination_vault_status.jpg" width="900"/>

Verify that `fk-secret-destination` is Active in Amsterdam and is a DEFAULT Vault. This is an independent Vault, not a Vault replica.

### Destination Master Encryption Key Status

<img src="04_secret_replication_destination_mek_status.jpg" width="900"/>

Verify that `fk-secret-destination-key` is Enabled and uses SOFTWARE protection with AES-256.

### Replica Secret Status

<img src="04_secret_replication_replica_secret_status.jpg" width="900"/>

Verify that `fk-replicated-app-config` is Active in the destination Vault.

### Replica Secret Details

<img src="04_secret_replication_replica_secret_details.jpg" width="900"/>

Verify the Destination replication role and the destination Vault and encryption key references. Manage replication through the source secret.

### IAM Authorization

<img src="04_secret_replication_dynamic_group.jpg" width="900"/>

Verify that `fk_secret_replication_dg` matches `vaultsecret` resources in the selected compartment.

### IAM Policy

<img src="04_secret_replication_iam_policy.jpg" width="900"/>

Verify that `fk_secret_replication_policy` grants the dynamic group `use vaults` and `use keys`, scoped to the destination Vault and key.

### Replication Work Request

<img src="04_secret_replication_replication_work_request.jpg" width="900"/>

Verify that `ReplicateSecret:eu-amsterdam-1:CREATE` completed with status Succeeded. The source apply can finish before the replica becomes readable.

---

## Cleanup

To remove all resources created by this example:

```bash
tofu destroy
```

Manage replication on the source secret. To disable it, remove its `replication_config` and
apply while the destination remains available. Write forwarding can be enabled through
`is_write_forward_enabled`, but the provider does not support updating/deleting replica secrets
directly; use the source configuration. See the
[provider contract](https://docs.oracle.com/en-us/iaas/tools/terraform-provider-oci/latest/docs/r/vault_secret.html).
Keep destination keys accessible until replicas and their retained versions are no longer needed.

Live destroy on 2026-12-01 completed successfully for all seven managed resources,
leaving an empty OpenTofu state. The IAM policy and Dynamic Group were deleted.
API reads confirmed PENDING_DELETION for both regional Vaults, both SOFTWARE keys,
and the source and replica secrets, with deletion scheduled for 2026-12-31.
Completion of destroy therefore does not mean these OCI resources are immediately erased.

---

## Summary

This example demonstrates:

- How to replicate an **OCI Vault secret** across regions
- How independent **DEFAULT Vaults** and **SOFTWARE MEKs** protect each regional copy
- How to authorize the source secret resource principal through a Dynamic Group and IAM policy
- How to verify asynchronous replication and account for scheduled deletion during cleanup

---

## Learn More

Visit [FoggyKitchen.com](https://foggykitchen.com/) for OCI, multicloud, and Terraform/OpenTofu learning resources.

---

## License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../LICENSE) for more details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
