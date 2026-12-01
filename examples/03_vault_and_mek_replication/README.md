# Example 03: OCI Vault and MEK Replication

Creates a `DEFAULT` Vault with an AES-256 software-protected master encryption key and one
cross-region Vault replica. The module checks `is_vault_replicable` on the source Vault.
Old nonreplicable Vaults fail this check; current service documentation allows replicable
virtual Vaults. The example explicitly sets `vault_type = "DEFAULT"` and
`protection_mode = "SOFTWARE"` to avoid dedicated Virtual Private Vaults and HSM-protected keys.
Do not switch to `VIRTUAL_PRIVATE` or `HSM` to work around a replication error;
check service support instead. This configuration is not a guarantee of zero total cost.

---

## Architecture Overview

<img src="03_vault_and_mek_replication_architecture.jpg" width="900"/>

This deployment creates:

- One primary `DEFAULT` Vault named `fk-replicated-vault`.
- One AES-256 `SOFTWARE` key named `fk-replicated-MEK`.
- One Vault replica in the destination region, including the replicated MEK.
- One compartment-scoped IAM policy allowing the KMS service to manage Vaults for replication.

Vault replication synchronizes keys and key versions, not secrets. Vault/key OCIDs remain the
same across regions. The `vault_replica` output supplies regional endpoints, region and status.
Use the replica crypto endpoint for cryptographic operations; manage keys in the source region.
Do not create another module to own the replica. This example does not configure database
Data Guard, workload failover or a standby database's encryption.

---

## Deployment Steps

Supply the usual OCI API-key authentication variables (`tenancy_ocid`, `user_ocid`,
`fingerprint`, `private_key_path`), `compartment_ocid`, `region` and `replica_region`.
For example use `eu-frankfurt-1` and `eu-amsterdam-1`; both regions must be subscribed
and belong to the same realm. Configure IAM before running the example.

```bash
tofu init
tofu plan
# Review costs and planned resources before applying.
tofu apply
```

---

## Runtime Notes

### IAM Authorization

The deploying principal needs Vault/key and IAM policy management permissions in the selected compartment.
The example creates `fk_vault_replication_policy`, granting `keymanagementservice`
`manage vaults` only in that compartment, as documented by
[Oracle](https://docs.oracle.com/en-us/iaas/Content/KeyManagement/Tasks/replicatingvaults.htm#Required_IAM_Policy).
The reusable Vault module does not create IAM; `policy.tf` composes it at example level.
The Vault module depends on this policy so it is retained until Vault cleanup completes.
This example uses the tenancy home region as `region` for IAM writes (Frankfurt in the lab).
IAM propagation can delay replication even after policy creation.

### Replication Readiness

These examples reference the local module (`../..`) so they exercise this checkout.
Mocked compatibility tests use OCI 9.12.1. A live deployment on 2026-12-01 used OCI
provider 9.15.0, with Frankfurt as primary and Amsterdam as replica. After adding the
compartment-scoped KMS service policy, replica creation completed in 1 minute 36 seconds.
Direct reads against Amsterdam confirmed the replica Vault was `ACTIVE` / `DEFAULT` and
`fk-replicated-MEK` was `ENABLED` / `SOFTWARE` / AES-256; both reported `is_primary = false`.
Cryptographic operations and failover have not been live-tested in this example.

Creating the replication request is not sufficient proof of readiness. The provider waits
for replica status `CREATED`; then verify the Vault and key in the destination region before
using them or taking screenshots. Creation time varies; do not rely on a fixed sleep.
Protect state and plans. Remove replicas while both regional Vaults and keys remain available,
and account for OCI scheduled-deletion retention when cleaning up source resources.

---

## OCI Console And Runtime Verification

The screenshots below show the primary in Frankfurt (`eu-frankfurt-1`) and the
replica in Amsterdam (`eu-amsterdam-1`). Wait for replication to complete before
checking the destination Vault and key.

### Primary Vault Status

<img src="03_vault_and_mek_replication_primary_vault_status.jpg" width="900"/>

Verify that `fk-replicated-vault` is Active in Frankfurt, with replication role
Source and Virtual Private set to No. Its management and cryptographic endpoints
use `eu-frankfurt-1`.

### Primary Master Encryption Key Status

<img src="03_vault_and_mek_replication_primary_mek_status.jpg" width="900"/>

Verify that `fk-replicated-MEK` is Enabled, uses SOFTWARE protection, and has
algorithm AES. The example configures a 32-byte (256-bit) key.

### Primary Master Encryption Key Versions

<img src="03_vault_and_mek_replication_primary_mek_versions.jpg" width="900"/>

Open the key's Versions tab and verify that the initial version is Enabled.
Record its version OCID for comparison with the destination region.

### Vault Replication Status

<img src="03_vault_and_mek_replication_primary_vault_replication.jpg" width="900"/>

Open View replica details on the primary Vault. Verify that the destination is
Amsterdam and the replication state is Created. The replica retains the source
Vault OCID and exposes management and cryptographic endpoints in `eu-amsterdam-1`.

### Replica Vault Status

<img src="03_vault_and_mek_replication_replica_vault_status.jpg" width="900"/>

Switch to Amsterdam and verify that the Vault is Active, its replication role is
Destination, and Virtual Private is No. The destination-Vault notice explains
that management operations are restricted; manage the Vault and keys in the
source region.

### Replica Master Encryption Key Status

<img src="03_vault_and_mek_replication_replica_mek_status.jpg" width="900"/>

Verify that `fk-replicated-MEK` is present and Enabled in Amsterdam, with SOFTWARE
protection and algorithm AES. This confirms that the key is visible in the
replica Vault; it is not a cryptographic round-trip test.

### Replica Master Encryption Key Versions

<img src="03_vault_and_mek_replication_replica_mek_versions.jpg" width="900"/>

Compare the enabled key version with the primary. These screenshots show the
same visible OCID suffix and creation timestamp; compare full OCIDs for a complete
identity check.

The captured console view also displays a "vault is being restored" warning.
Separate API reads during this deployment confirmed that the destination Vault
was ACTIVE and the key was ENABLED. If the warning appears during your deployment,
refresh the view and verify the current API states before using the replica.

### IAM Policy

<img src="03_vault_and_mek_replication_iam_policy.jpg" width="900"/>

Verify that `fk_vault_replication_policy` is Active and grants the
`keymanagementservice` service permission to manage Vaults only in the selected
compartment. This is a service-principal policy; no workload dynamic group is
created by this example.

---

## Cleanup

To remove all resources created by this example:

```bash
tofu destroy
```

Set `replica_region = null` in the module call to remove replication. Changing its region
replaces the replica. OCI allows one replica per source Vault; retain keys needed by encrypted
workloads and backups before removing resources.

A live destroy on 2026-12-01 completed successfully for all four managed resources:
replica removal took 1 minute 3 seconds, Vault deletion scheduling took 54 seconds,
and the IAM policy was removed afterward. OpenTofu state was empty after cleanup;
source Vault/key deletion remains subject to OCI retention.

---

## Summary

This example demonstrates:

- How to replicate a **DEFAULT OCI Vault** and its **SOFTWARE MEK** across regions
- How to authorize the KMS service with a compartment-scoped IAM policy
- How to verify replica readiness and shared key versions in the destination region
- How replica removal differs from scheduled source Vault and key deletion

---

## Learn More

Visit [FoggyKitchen.com](https://foggykitchen.com/) for OCI, multicloud, and Terraform/OpenTofu learning resources.

---

## License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../LICENSE) for more details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
