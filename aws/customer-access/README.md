# Keyron: módulo `customer-access` para AWS

Módulo de OpenTofu e Terraform que conecta uma conta AWS da sua empresa ao Keyron. É tudo o que o Keyron recebe na conta:

- **a role `keyron-reader`**, que só a identidade do Keyron pode assumir, e só com o `ExternalId` da sua empresa. Cada sessão dura no máximo 15 minutos, e nenhuma chave de acesso é criada;
- **a política `keyron-inventory-read`**, com somente ações `Describe`, `List` e `Get` de configuração, para o inventário. A lista completa está em [`inventory-read.json`](inventory-read.json).

Opcionalmente, **os eventos do CloudTrail** (seção [Eventos](#eventos-opcional)): a role `keyron-events`, que só o EventBridge desta conta assume e que só envia eventos ao barramento da sua empresa no Keyron, e uma regra por região que encaminha as chamadas de escrita.

Nada aqui dá ao Keyron permissão de escrita, nem de ler dados: o Keyron não lê objetos do S3, código de funções Lambda, segredos, parâmetros nem dados de usuário de instâncias. Para desfazer, basta remover o módulo e rodar `apply`.

> Componente do [Keyron customer kit](../../README.md). Cada versão é uma tag `aws-customer-access/vX.Y.Z` que nunca é movida. Mudanças entre versões ficam no [CHANGELOG](CHANGELOG.md).

## Antes de começar

O Keyron informa, na tela **Administração → Conectar sua nuvem**:

- a **identidade do Keyron**: `arn:aws:iam::<conta-keyron>:role/<role-do-keyron>`;
- o **ExternalId** da sua empresa: `keyron-<valor-da-sua-empresa>`.

A mesma tela mostra o `main.tf` abaixo já preenchido.

**Ferramentas:** OpenTofu ou Terraform 1.10 ou mais novo e a AWS CLI, com acesso à conta que será conectada.

**Permissões de quem aplica**, na conta conectada (o Keyron não recebe essas permissões): criar e alterar roles e políticas inline do IAM (`iam:CreateRole`, `iam:PutRolePolicy`, `iam:GetRole`, `iam:GetRolePolicy`, `iam:TagRole` e, para remover, `iam:DeleteRole` e `iam:DeleteRolePolicy`).

## Uso

1. Numa pasta nova, ou no repositório de infraestrutura da sua empresa, crie o `main.tf`:

   ```hcl
   terraform {
     # Recomendado: estado remoto no seu bucket.
     # backend "s3" {
     #   bucket = "<seu-bucket-de-estado>"
     #   key    = "keyron/terraform.tfstate"
     #   region = "sa-east-1"
     # }
   }

   provider "aws" {
     region = "sa-east-1"
   }

   module "keyron" {
     source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access?ref=aws-customer-access/v1.3.0"

     keyron_principal_arn = "arn:aws:iam::<conta-keyron>:role/<role-do-keyron>"
     external_id          = "keyron-<valor-da-sua-empresa>"
   }

   output "account_id" {
     value = module.keyron.account_id
   }
   ```

   A role é global (IAM): a região do provedor não muda o que é criado.

2. Rode (com Terraform, troque `tofu` por `terraform`):

   ```sh
   tofu init
   tofu plan    # confira: 1 role e 1 política inline, nada mais
   tofu apply
   tofu output account_id
   ```

3. Em **Conectar sua nuvem**, informe o **id da conta**, as **regiões** que a sua empresa usa e, se quiser, um **nome** para a conta. O Keyron só lê essas regiões, mais os serviços globais (IAM e a lista de buckets do S3).

Para mais de uma conta, aplique o módulo em cada uma, com o mesmo `external_id`.

## O que o Keyron lê

| Serviço | O quê |
|---|---|
| EC2 | instâncias, VPCs, subnets e security groups (sem dados de usuário) |
| RDS | instâncias de banco (configuração, sem dados) |
| S3 | buckets: região, versionamento, bloqueio de acesso público, criptografia e tags (sem objetos nem políticas de bucket) |
| Lambda | funções: runtime, memória, rede e role (sem código nem variáveis de ambiente) |
| ECS | clusters e serviços |
| IAM | roles: nome, caminho e tags (sem as políticas); o alias da conta, para mostrar ao lado do id |
| SQS e SNS | filas e tópicos: configuração e tags (sem mensagens) |

Toda chamada que o Keyron faz com a role fica registrada no Keyron e aparece para a sua empresa. Na sua conta, as chamadas aparecem no CloudTrail com o nome de sessão `keyron-<sua-empresa>`.

## Eventos (opcional)

Com os eventos, o Keyron vê cada mudança na hora, com quem fez, e a compara com os registros de mudança. Sem eles, o Keyron só vê o estado na próxima leitura do inventário.

**O que vai para o Keyron:** só as chamadas de **escrita** que o CloudTrail registra (`readOnly = false`), nunca leituras nem eventos de dados (objetos do S3, invocações de Lambda). Antes de guardar, o Keyron remove os campos que podem ter segredo, como variáveis de ambiente e definições de contêiner.

**Pré-requisitos:**

- uma trilha do CloudTrail ativa com management events, em todas as regiões. Sem trilha, o EventBridge não recebe essas chamadas;
- o **barramento da sua empresa** no Keyron, mostrado em **Conectar sua nuvem** (`arn:aws:events:sa-east-1:<conta-keyron>:event-bus/keyron-...`). O Keyron só aceita eventos das contas que a sua empresa conectou;
- permissões de quem aplica: além das do IAM acima, `events:PutRule`, `events:PutTargets`, `events:DescribeRule`, `events:ListTargetsByRule`, `events:TagResource` e `iam:PassRole` na role `keyron-events`, em cada região.

**Uso:** informe `event_bus_arn` no módulo e aplique o `events-region` em cada região que a sua empresa usa e **também em us-east-1**, onde a AWS entrega as chamadas de serviços globais, como o IAM:

```hcl
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

module "keyron" {
  source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access?ref=aws-customer-access/v1.3.0"

  keyron_principal_arn = "arn:aws:iam::<conta-keyron>:role/<role-do-keyron>"
  external_id          = "keyron-<valor-da-sua-empresa>"
  event_bus_arn        = "arn:aws:events:sa-east-1:<conta-keyron>:event-bus/keyron-<ambiente>-tnt-<sua-empresa>"
}

module "keyron_events_sa_east_1" {
  source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access/events-region?ref=aws-customer-access/v1.3.0"

  event_bus_arn   = "arn:aws:events:sa-east-1:<conta-keyron>:event-bus/keyron-<ambiente>-tnt-<sua-empresa>"
  events_role_arn = module.keyron.events_role_arn
}

module "keyron_events_us_east_1" {
  source    = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access/events-region?ref=aws-customer-access/v1.3.0"
  providers = { aws = aws.us_east_1 }

  event_bus_arn   = "arn:aws:events:sa-east-1:<conta-keyron>:event-bus/keyron-<ambiente>-tnt-<sua-empresa>"
  events_role_arn = module.keyron.events_role_arn
}
```

A regra de cada região só encaminha: nada fica guardado fora de São Paulo. **Se a sua organização tem uma SCP que nega regiões fora do Brasil**, ela precisa de uma exceção em us-east-1 para as ações do EventBridge acima e para o `events:PutEvents` da role `keyron-events`. O custo é o do EventBridge entre contas, cobrado por evento encaminhado.

## pgAudit do RDS (opcional)

Com o pgAudit, o Keyron vê as mudanças **dentro** dos bancos RDS for PostgreSQL: criação e alteração de tabelas (DDL), de papéis e permissões (ROLE) e, se a sua empresa quiser, escritas de contas de pessoas (WRITE). Cada linha vira uma mudança da instância, feita por uma conta de banco que a sua empresa diz no Keyron se é uma pessoa, um pipeline de migração ou uma conta compartilhada.

**O que vai para o Keyron:** só as linhas `AUDIT:` do log `postgresql`, pela assinatura do log group no destino da sua empresa no Keyron, em São Paulo. **O Keyron remove o texto do comando, os parâmetros e o IP de origem antes de guardar**; ficam quem, quando, o banco, o objeto e o tipo de comando. Os logs da sua conta e a retenção deles não mudam.

**Pré-requisitos, na sua instância** (o módulo não muda o seu banco):

- no parameter group: `shared_preload_libraries` com `pgaudit` (mantendo o que já existe) e reboot; `pgaudit.log = ddl,role` (inclua `write` só se quiser as escritas); `pgaudit.log_parameter = 0`;
- em cada banco auditado, `CREATE EXTENSION pgaudit;` com o usuário mestre;
- a exportação do log `postgresql` para o CloudWatch Logs;
- a instância em sa-east-1, a região do destino.

**Uso:** no módulo, informe o destino mostrado em **Conectar sua nuvem** e os log groups:

```hcl
module "keyron" {
  source = "git::https://github.com/Keyron-Tech/keyron-customer-kit.git//aws/customer-access?ref=aws-customer-access/v1.3.0"

  keyron_principal_arn    = "arn:aws:iam::<conta-keyron>:role/<role-do-keyron>"
  external_id             = "keyron-<valor-da-sua-empresa>"
  pgaudit_destination_arn = "arn:aws:logs:sa-east-1:<conta-keyron>:destination:keyron-<ambiente>-tnt-<sua-empresa>-pgaudit"
  pgaudit_log_groups      = ["/aws/rds/instance/<sua-instancia>/postgresql"]
}
```

Permissões de quem aplica: `logs:PutSubscriptionFilter`, `logs:DescribeSubscriptionFilters` e, para remover, `logs:DeleteSubscriptionFilter`. O custo é o do CloudWatch Logs na sua conta, que você já paga pela exportação, e cada log group aceita até duas assinaturas.

## Remover

Remova os blocos `module "keyron"` e `module "keyron_events_*"` e rode `tofu apply`, ou apague as roles `keyron-reader` e `keyron-events`, as regras `keyron-cloudtrail-writes` e as assinaturas `keyron-pgaudit` no console. O Keyron deixa de ler a conta na próxima leitura e de receber os eventos na hora.
