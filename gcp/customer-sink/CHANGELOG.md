# Changelog

Versões do módulo `gcp/customer-sink`. Cada versão é uma tag `gcp-customer-sink/vX.Y.Z` imutável no repositório `keyron-customer-kit`.

## 1.0.0 (2026-11-16)

Primeira versão publicada.

- Um log sink por projeto, só com os logs de auditoria Admin Activity, para o tópico do tenant no Keyron.
- Papéis de leitura `roles/cloudasset.viewer` e `roles/browser` para a conta de serviço do tenant no Keyron.
- Opcional `cloudsql_audit`: entradas do pgAudit do Cloud SQL para PostgreSQL.
- Opcional `os_inventory`: OS Config ligado, para o inventário de pacotes das VMs.
- Opcional `exclusions`: exclusões documentadas no filtro do sink.
