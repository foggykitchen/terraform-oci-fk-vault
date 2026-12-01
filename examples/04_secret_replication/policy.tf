# IAM writes use the primary provider; region must be the tenancy home region.
module "secret_dynamic_group" {
  source = "git::https://github.com/foggykitchen/terraform-oci-fk-policy.git?ref=v0.2.0"

  tenancy_ocid = var.tenancy_ocid
  dynamic_group = {
    name          = "fk_secret_replication_dg"
    description   = "Source secret resource principals for the replication example."
    matching_rule = "ALL {resource.type = 'vaultsecret', resource.compartment.id = '${var.compartment_ocid}'}"
  }
}

module "secret_replication_policy" {
  source = "git::https://github.com/foggykitchen/terraform-oci-fk-policy.git?ref=v0.2.0"

  tenancy_ocid = var.tenancy_ocid
  policies = [{
    name        = "fk_secret_replication_policy"
    description = "Allow secret resource principals to use the destination Vault and key."
    statements = [
      "Allow dynamic-group id ${module.secret_dynamic_group.dynamic_group_id} to use vaults in compartment id ${var.compartment_ocid} where target.vault.id = '${module.destination.vault_id}'",
      "Allow dynamic-group id ${module.secret_dynamic_group.dynamic_group_id} to use keys in compartment id ${var.compartment_ocid} where target.key.id = '${module.destination.key_ids["primary"]}'"
    ]
  }]
}
