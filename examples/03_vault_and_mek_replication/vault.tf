module "vault" {
  source = "../.."

  depends_on = [oci_identity_policy.vault_replication]

  name             = "fk-replicated-vault"
  compartment_ocid = var.compartment_ocid
  replica_region   = var.replica_region
  vault_type       = "DEFAULT"

  keys = {
    primary = {
      display_name    = "fk-replicated-MEK"
      protection_mode = "SOFTWARE"
      key_shape = {
        algorithm = "AES"
        length    = 32
      }
    }
  }
}
