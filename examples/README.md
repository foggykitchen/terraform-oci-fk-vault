# OCI Vault with Terraform/OpenTofu - Training Examples

This directory contains runnable examples for the **terraform-oci-fk-vault** module.
The examples focus on practical OCI Vault deployment patterns, from a basic Vault and KMS key to workload integration and cross-region replication.

These examples are part of the **[FoggyKitchen.com training ecosystem](https://foggykitchen.com/courses-2/)** and are used across OCI and multicloud courses covering security foundations, key management, secrets management, and workload integration.

---

## Published Examples

| Example | Title | Key Topics |
|:-------:|:------|:-----------|
| 01 | [Basic Vault](01_basic_vault/README.md) | DEFAULT Vault, SOFTWARE AES key, baseline key management |
| 02 | [Private Vault Access with Secret and Workload](02_vault_with_secret_and_workload/README.md) | Private workload, Service Gateway, secret retrieval, instance-principal IAM |
| 03 | [Vault and MEK Replication](03_vault_and_mek_replication/README.md) | Cross-region Vault/MEK replication, regional endpoints, KMS service IAM |
| 04 | [Secret Replication](04_secret_replication/README.md) | Independent regional Vaults and MEKs, secret replication, resource-principal IAM |

---

## How to Use

Each example directory contains:

- Terraform/OpenTofu configuration (`.tf`)
- A focused `README.md` explaining the goal of the example
- A minimal, runnable architecture

To run the basic Vault example:

```bash
cd examples/01_basic_vault
tofu init
tofu plan
tofu apply
```

To run the private Vault access with secret and workload example:

```bash
cd examples/02_vault_with_secret_and_workload
tofu init
tofu plan
tofu apply
```

To run Vault and MEK replication, use `examples/03_vault_and_mek_replication`.
For secret replication between independent Vaults, use `examples/04_secret_replication`.
Follow each example's README for authentication, region selection, IAM requirements,
secret input and replication verification before running the same commands.
Both replication examples use DEFAULT Vaults and SOFTWARE keys.

---

## Design Principles

- One example = one architectural goal
- No unused or placeholder infrastructure resources
- Clear separation of concerns between Vault, KMS keys, secrets, networking, and workloads
- Examples designed to integrate with other FoggyKitchen modules such as VCN, NSG, and Compute
- Supply real secret values through protected inputs and secure state storage; example 04 requires an explicit secret value

---

## Related Resources

- [FoggyKitchen OCI Vault Module (terraform-oci-fk-vault)](../)
- [FoggyKitchen OCI IAM Policy Module (terraform-oci-fk-policy)](https://github.com/foggykitchen/terraform-oci-fk-policy)
- [FoggyKitchen OCI VCN Module (terraform-oci-fk-vcn)](https://github.com/foggykitchen/terraform-oci-fk-vcn)
- [FoggyKitchen OCI NSG Module (terraform-oci-fk-nsg)](https://github.com/foggykitchen/terraform-oci-fk-nsg)
- [FoggyKitchen OCI Compute Module (terraform-oci-fk-compute)](https://github.com/foggykitchen/terraform-oci-fk-compute)
- [FoggyKitchen Azure Key Vault Module (terraform-az-fk-key-vault)](https://github.com/foggykitchen/terraform-az-fk-key-vault)

---

## License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
