output "source_secret_id" {
  value = module.source.secret_ids["app_config"]
}

output "destination_vault_id" {
  value = module.destination.vault_id
}
