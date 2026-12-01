module "destination" {
  source    = "../.."
  providers = { oci = oci.replica }

  name             = "fk-secret-destination"
  compartment_ocid = var.compartment_ocid
  vault_type       = "DEFAULT"

  keys = {
    primary = {
      display_name    = "fk-secret-destination-key"
      protection_mode = "SOFTWARE"
      key_shape = {
        algorithm = "AES"
        length    = 32
      }
    }
  }
}

module "source" {
  source = "../.."

  depends_on = [module.secret_replication_policy]

  name             = "fk-secret-source"
  compartment_ocid = var.compartment_ocid
  vault_type       = "DEFAULT"

  keys = {
    primary = {
      display_name    = "fk-secret-source-key"
      protection_mode = "SOFTWARE"
      key_shape = {
        algorithm = "AES"
        length    = 32
      }
    }
  }

  secrets = {
    app_config = {
      secret_name = "fk-replicated-app-config"
      replication_config = {
        is_write_forward_enabled = false
        replication_targets = [{
          target_region   = var.replica_region
          target_vault_id = module.destination.vault_id
          target_key_id   = module.destination.key_ids["primary"]
        }]
      }
    }
  }
  secret_contents = { app_config = var.app_config_value }
}
