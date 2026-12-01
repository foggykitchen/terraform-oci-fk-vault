# This example uses the tenancy home region (Frankfurt) as its primary region.
resource "oci_identity_policy" "vault_replication" {
  compartment_id = var.compartment_ocid
  name           = "fk_vault_replication_policy"
  description    = "Allow the KMS service to replicate Vaults in the lab compartment."
  statements = [
    "Allow service keymanagementservice to manage vaults in compartment id ${var.compartment_ocid}"
  ]
}
