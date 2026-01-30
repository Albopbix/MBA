# Dicionário de Dados - JusAnalytics

## Visão Geral

Este documento descreve todas as tabelas e campos utilizados no projeto JusAnalytics, uma plataforma de analytics para análise de processos jurídicos.

---

## 📊 Tabelas

### 1. `users` - Usuários da Plataforma

Armazena informações dos usuários cadastrados na plataforma.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `user_id` | UUID | Identificador único do usuário | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `created_at` | TIMESTAMP | Data de criação da conta | `2024-01-15 10:30:00` |
| `email` | VARCHAR(255) | Email do usuário | `advogado@escritorio.com` |
| `user_type` | VARCHAR(50) | Tipo de usuário | `advogado`, `estudante`, `empresa` |
| `plan_type` | VARCHAR(50) | Tipo de plano | `free`, `basic`, `premium`, `enterprise` |
| `acquisition_source` | VARCHAR(100) | Canal de aquisição | `organic`, `paid_search`, `referral`, `social` |
| `state` | VARCHAR(2) | Estado do usuário | `SP`, `RJ`, `MG` |
| `is_active` | BOOLEAN | Se o usuário está ativo | `true`, `false` |

---

### 2. `sessions` - Sessões de Uso

Registra cada sessão de acesso à plataforma.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `session_id` | UUID | Identificador único da sessão | `s1s2s3s4-a5b6-7890-cdef-123456789abc` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `session_start` | TIMESTAMP | Início da sessão | `2024-01-15 14:00:00` |
| `session_end` | TIMESTAMP | Fim da sessão | `2024-01-15 14:35:00` |
| `device_type` | VARCHAR(50) | Tipo de dispositivo | `desktop`, `mobile`, `tablet` |
| `browser` | VARCHAR(50) | Navegador utilizado | `Chrome`, `Safari`, `Firefox` |
| `pages_viewed` | INTEGER | Número de páginas visitadas | `12` |

---

### 3. `events` - Eventos de Usuário

Rastreia todas as ações realizadas pelos usuários na plataforma.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `event_id` | UUID | Identificador único do evento | `e1e2e3e4-f5g6-7890-hijk-lmnopqrstuvw` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `session_id` | UUID | FK para tabela sessions | `s1s2s3s4-a5b6-7890-cdef-123456789abc` |
| `event_timestamp` | TIMESTAMP | Momento do evento | `2024-01-15 14:05:32` |
| `event_type` | VARCHAR(100) | Tipo de evento | Ver lista abaixo |
| `event_properties` | JSONB | Propriedades adicionais do evento | `{"processo_id": "123", "tribunal": "TJSP"}` |

**Tipos de Eventos (`event_type`):**

| Evento | Descrição | Categoria |
|--------|-----------|-----------|
| `page_view` | Visualização de página | Navegação |
| `search_query` | Busca de processo/jurisprudência | Busca |
| `search_result_click` | Clique em resultado de busca | Busca |
| `process_view` | Visualização de processo | Engajamento |
| `process_save` | Salvou processo nos favoritos | Engajamento |
| `document_download` | Download de documento | Engajamento |
| `alert_create` | Criou alerta de processo | Funcionalidade |
| `alert_triggered` | Alerta disparado | Funcionalidade |
| `subscription_start` | Início de assinatura | Conversão |
| `subscription_cancel` | Cancelamento de assinatura | Churn |
| `payment_success` | Pagamento realizado | Conversão |
| `nps_response` | Resposta ao NPS | Feedback |

---

### 4. `subscriptions` - Assinaturas

Controla as assinaturas dos usuários.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `subscription_id` | UUID | Identificador único da assinatura | `sub123-456-789` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `plan_type` | VARCHAR(50) | Tipo de plano | `basic`, `premium`, `enterprise` |
| `price_monthly` | DECIMAL(10,2) | Valor mensal | `49.90` |
| `started_at` | TIMESTAMP | Data de início | `2024-01-15 00:00:00` |
| `ended_at` | TIMESTAMP | Data de término (se cancelado) | `2024-06-15 00:00:00` |
| `status` | VARCHAR(50) | Status da assinatura | `active`, `cancelled`, `expired` |
| `cancellation_reason` | VARCHAR(255) | Motivo do cancelamento | `price`, `not_using`, `competitor` |

---

### 5. `nps_responses` - Pesquisas NPS

Armazena respostas das pesquisas de NPS.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `response_id` | UUID | Identificador único | `nps123-456` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `score` | INTEGER | Nota NPS (0-10) | `9` |
| `feedback` | TEXT | Comentário do usuário | `"Excelente plataforma!"` |
| `submitted_at` | TIMESTAMP | Data da resposta | `2024-01-20 15:30:00` |

---

### 6. `ab_tests` - Testes A/B

Configuração dos testes A/B realizados.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `test_id` | UUID | Identificador único do teste | `test123-456` |
| `test_name` | VARCHAR(255) | Nome do teste | `new_search_ui_v2` |
| `description` | TEXT | Descrição do teste | `Teste da nova interface de busca` |
| `started_at` | TIMESTAMP | Data de início | `2024-02-01 00:00:00` |
| `ended_at` | TIMESTAMP | Data de término | `2024-02-28 23:59:59` |
| `status` | VARCHAR(50) | Status do teste | `running`, `completed`, `stopped` |

---

### 7. `ab_test_assignments` - Atribuições de Teste A/B

Registra qual variante cada usuário recebeu em cada teste.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `assignment_id` | UUID | Identificador único | `assign123-456` |
| `test_id` | UUID | FK para tabela ab_tests | `test123-456` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `variant` | VARCHAR(50) | Variante atribuída | `control`, `treatment` |
| `assigned_at` | TIMESTAMP | Data da atribuição | `2024-02-01 10:30:00` |

---

### 8. `funnel_events` - Eventos de Funil

Rastreia a progressão dos usuários pelo funil de conversão.

| Campo | Tipo | Descrição | Exemplo |
|-------|------|-----------|---------|
| `funnel_event_id` | UUID | Identificador único | `fun123-456` |
| `user_id` | UUID | FK para tabela users | `a1b2c3d4-e5f6-7890-abcd-ef1234567890` |
| `funnel_step` | VARCHAR(100) | Etapa do funil | Ver lista abaixo |
| `completed_at` | TIMESTAMP | Data de conclusão | `2024-01-15 10:30:00` |

**Etapas do Funil (`funnel_step`):**

| Ordem | Etapa | Descrição |
|-------|-------|-----------|
| 1 | `visit` | Primeira visita ao site |
| 2 | `signup` | Cadastro na plataforma |
| 3 | `activation` | Primeira ação de valor (busca ou visualização) |
| 4 | `engagement` | Uso recorrente (3+ sessões em 7 dias) |
| 5 | `conversion` | Conversão para plano pago |
| 6 | `retention` | Retenção (ativo por 30+ dias) |

---

## 📐 Métricas Calculadas

### Métricas de Engajamento

| Métrica | Fórmula | Descrição |
|---------|---------|-----------|
| **DAU** | COUNT(DISTINCT user_id) WHERE date = today | Usuários ativos diários |
| **WAU** | COUNT(DISTINCT user_id) WHERE date >= today - 7 | Usuários ativos semanais |
| **MAU** | COUNT(DISTINCT user_id) WHERE date >= today - 30 | Usuários ativos mensais |
| **Stickiness** | DAU / MAU | Proporção de uso diário vs mensal |
| **Avg Session Duration** | AVG(session_end - session_start) | Duração média das sessões |

### Métricas de Retenção

| Métrica | Fórmula | Descrição |
|---------|---------|-----------|
| **D1 Retention** | Users active on day 1 / Users created on day 0 | Retenção no dia 1 |
| **D7 Retention** | Users active on day 7 / Users created on day 0 | Retenção na semana 1 |
| **D30 Retention** | Users active on day 30 / Users created on day 0 | Retenção no mês 1 |
| **Churn Rate** | Lost customers / Total customers at start | Taxa de cancelamento |

### Métricas de Conversão

| Métrica | Fórmula | Descrição |
|---------|---------|-----------|
| **Conversion Rate** | Paying users / Total users | Taxa de conversão para pago |
| **Trial to Paid** | Converted from trial / Started trial | Conversão de trial |
| **Funnel Drop-off** | Users at step N - Users at step N+1 | Abandono entre etapas |

### Métricas de Negócio

| Métrica | Fórmula | Descrição |
|---------|---------|-----------|
| **LTV** | ARPU × Average Customer Lifetime | Valor do tempo de vida |
| **CAC** | Total acquisition cost / New customers | Custo de aquisição |
| **LTV:CAC Ratio** | LTV / CAC | Proporção LTV para CAC |
| **NPS** | % Promoters - % Detractors | Net Promoter Score |
| **ARPU** | Total revenue / Active users | Receita média por usuário |

---

## 🔗 Relacionamentos

```
users (1) ----< (N) sessions
users (1) ----< (N) events
users (1) ----< (N) subscriptions
users (1) ----< (N) nps_responses
users (1) ----< (N) ab_test_assignments
users (1) ----< (N) funnel_events
sessions (1) ----< (N) events
ab_tests (1) ----< (N) ab_test_assignments
```

---

## 📝 Notas Importantes

1. **Timezone**: Todos os timestamps estão em UTC
2. **UUIDs**: Utilizamos UUID v4 para todos os identificadores
3. **Soft Delete**: Usuários não são deletados, apenas marcados como `is_active = false`
4. **JSONB**: Campos de propriedades utilizam JSONB para flexibilidade
5. **Índices**: Recomenda-se criar índices em `user_id`, `event_timestamp`, `session_start`

---

*Última atualização: Janeiro 2024*
