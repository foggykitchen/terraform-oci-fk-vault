variable "tenancy_ocid" {
  type = string
}

variable "user_ocid" {
  type = string
}

variable "fingerprint" {
  type = string
}

variable "private_key_path" {
  type = string
}

variable "region" {
  type = string
}

variable "compartment_ocid" {
  type = string
}

variable "replica_region" {
  type = string
  validation {
    condition     = length(trimspace(var.replica_region)) > 0 && var.replica_region != var.region
    error_message = "replica_region must be nonempty and different from region."
  }
}

variable "app_config_value" {
  type        = string
  sensitive   = true
  description = "Secret content supplied at runtime using TF_VAR_app_config_value."
}
