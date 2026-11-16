# Keyron: módulo `customer-sink` para Google Cloud

Módulo de OpenTofu e Terraform que conecta projetos do Google Cloud da sua empresa ao Keyron. É tudo o que o Keyron recebe no seu ambiente:

- **um log sink por projeto**, que envia **somente** os logs de auditoria Admin Activity (escritas de configuração, incluindo a API do Kubernetes no GKE) para o tópico da sua empresa no Keyron;
- **os papéis `roles/cloudasset.viewer` e `roles/browser`** para a conta de serviço da sua empresa no Keyron. Somente leitura, sem chaves.

Nada aqui dá ao Keyron permissão de escrita. Para desfazer, basta remover o módulo e rodar `apply`.

> Componente do [Keyron customer kit](../../README.md). Cada versão é uma tag `gcp-customer-sink/vX.Y.Z` que nunca é movida. Mudanças entre versões ficam no [CHANGELOG](CHANGELOG.md).

## Antes de começar

O Keyron informa, na tela **Administração → Conectar sua nuvem**:

- o **tópico** da sua empresa: `projects/<ponte-keyron>/topics/tenant-<sua-empresa>-audit-events`;
- a **conta de serviço** da sua empresa: `tnt-<sua-empresa>@<ponte-keyron>.iam.gserviceaccount.com`.

A mesma tela mostra o `main.tf` abaixo já preenchido.

**Ferramentas:** OpenTofu ou Terraform 1.10 ou mais novo e a CLI `gcloud`.

**Papéis de quem aplica**, em cada projeto conectado (o Keyron não recebe esses papéis):

| Papel | Para |
|---|---|
| `roles/logging.configWriter` | criar o log sink |
| `roles/resourcemanager.projectIamAdmin` | conceder os papéis de leitura (e, com `cloudsql_audit`, ligar a auditoria do Cloud SQL) |
| `roles/serviceusage.serviceUsageAdmin` | só com `os_inventory`: ligar a API do OS Config |
| `roles/compute.instanceAdmin.v1` | só com `os_inventory`: gravar o metadado de projeto `enable-osconfig` |

## Uso

1. Numa pasta nova, ou no repositório de infraestrutura da sua empresa, crie o `main.tf`:

   ```hcl
   terraform {
     # Recomendado: estado remoto no seu bucket.
     # backend "gcs" {
     #   bucket = "<seu-bucket-de-estado>"
     #   prefix = "keyron"
     # }
   }

   provider "google" {}

   module "keyron" {
     source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//gcp/customer-sink?ref=gcp-customer-sink/v1.0.0"

     project_ids            = ["<projeto-de-producao>", "<projeto-de-homologacao>"]
     destination_topic      = "projects/<ponte-keyron>/topics/tenant-<sua-empresa>-audit-events"
     keyron_service_account = "tnt-<sua-empresa>@<ponte-keyron>.iam.gserviceaccount.com"
   }

   output "sink_writer_identities" {
     value = module.keyron.sink_writer_identities
   }
   ```

2. Rode (com Terraform, troque `tofu` por `terraform`):

   ```sh
   gcloud auth application-default login
   tofu init
   tofu plan    # confira: por projeto, 1 sink e 2 papéis de leitura, nada mais
   tofu apply
   tofu output -json sink_writer_identities
   ```

3. Informe ao Keyron, na mesma tela, os projetos e as identidades da saída `sink_writer_identities` (`serviceAccount:service-…@gcp-sa-logging.iam.gserviceaccount.com`). O Keyron dá a cada identidade permissão para publicar **somente** no tópico da sua empresa. Até lá, o Google retém as mensagens do sink por um tempo limitado.

O Keyron confere sozinho os papéis concedidos e o primeiro evento recebido, e a tela mostra o resultado.

## Variáveis

| Variável | Obrigatória | Descrição |
|---|---|---|
| `project_ids` | sim | Projetos conectados. Projetos específicos, nunca a organização inteira. |
| `destination_topic` | sim | Tópico da sua empresa no Keyron. |
| `keyron_service_account` | sim | Conta de serviço da sua empresa no Keyron. |
| `exclusions` | não | Exclusões no filtro do sink (veja abaixo). |
| `cloudsql_audit` | não | Também envia as entradas do pgAudit do Cloud SQL para PostgreSQL. Padrão `false`. |
| `manage_cloudsql_audit_config` | não | Com `cloudsql_audit`, liga os logs de Data Access do Cloud SQL em cada projeto. Use `false` se a configuração de auditoria é gerenciada em outro lugar. Padrão `true`. |
| `os_inventory` | não | Liga o OS Config no projeto para o Keyron ler os pacotes instalados nas VMs. Padrão `false`. |

## Saída

`sink_writer_identities`: um mapa de projeto para a identidade do sink. É o que você informa ao Keyron.

## Filtro do sink

```
logName:"cloudaudit.googleapis.com%2Factivity"
```

Com `cloudsql_audit = true`, entra também, e somente:

```
logName:"cloudaudit.googleapis.com%2Fdata_access" AND resource.type="cloudsql_database" AND protoPayload.request."@type"="type.googleapis.com/google.cloud.sql.audit.v1.PgAuditEntry"
```

O Keyron descarta o texto do comando e os valores antes de gravar qualquer coisa. Nos bancos, é preciso ligar as flags `cloudsql.enable_pgaudit = on` e `pgaudit.log = ddl,role` e rodar `CREATE EXTENSION pgaudit;`.

## Exclusões

`exclusions` serve só para entradas de altíssimo volume e baixo valor (por exemplo, renovação de *lease* de eleição de líder no Kubernetes). Cada exclusão tem nome e descrição e fica visível no seu código. Nunca deve ser usada para esconder alterações: o que é excluído fica fora da detecção.

## Políticas que podem bloquear

Se a sua organização usa a política **Domain Restricted Sharing** (`iam.allowedPolicyMemberDomains`), o vínculo da conta de serviço do Keyron aos projetos é recusado até você abrir uma exceção para ela nos projetos conectados.

## Sem OpenTofu nem Terraform

A página de configuração do Keyron mostra o equivalente em `gcloud`, só para o básico (sink e papéis de leitura). As opções `cloudsql_audit`, `os_inventory` e `exclusions` existem só neste módulo.

## Testes

`tofu test` (ou `terraform test`) roda os testes de `tests/` com provedor simulado, sem credenciais. Eles conferem que o módulo concede exatamente o que está descrito aqui.

## Licença

[Apache 2.0](../../LICENSE).
