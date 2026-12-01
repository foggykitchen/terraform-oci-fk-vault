# Changelog

## v0.3.0 — 2026-12-01

- Add optional cross-region Vault and MEK replication through `replica_region` and the `vault_replica` output.
- Add per-secret `replication_config` with destination Vault/key targets and optional write forwarding.
- Add examples 03 and 04 with DEFAULT Vaults, SOFTWARE keys, scoped IAM, architecture diagrams and console screenshots.
- Verify creation, replication and cleanup in Frankfurt and Amsterdam with OCI provider 9.15.0; document asynchronous replication and scheduled deletion.
- Extend OCI 9.12.1 mocked tests and CI validation to both replication examples.

## v0.2.0 — 2026-11-12

- BREAKING: require OCI provider >= 9.12.1, < 10.0.0 and OpenTofu >= 1.11.0.
- Preserve previous local module/example work in separate commits.
- Update embedded examples and dependency pins; add plan-only mocked test coverage.
- Preserve the module input/output contract and resource addresses.
