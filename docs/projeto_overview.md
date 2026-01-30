# JusAnalytics - Visão Geral do Projeto

## Resumo Executivo

JusAnalytics é um projeto de Product Analytics que simula a análise de uma plataforma jurídica digital. O projeto demonstra competências essenciais para um Analista de Dados, incluindo SQL avançado, análise estatística, visualização de dados e geração de insights acionáveis.

## Objetivos do Projeto

### Objetivo Principal
Demonstrar proficiência em análise de dados de produto, desde a modelagem de dados até a apresentação de insights para stakeholders.

### Objetivos Específicos
1. Construir um data warehouse simulado com dados realistas
2. Desenvolver queries SQL complexas para cálculo de KPIs
3. Realizar análises estatísticas robustas
4. Criar visualizações interativas
5. Gerar insights acionáveis para negócio

## Escopo do Projeto

### Dados Simulados
- **10.000 usuários** com perfis variados
- **~500.000 sessões** de uso
- **~1.500.000 eventos** de comportamento
- **~4.000 assinaturas** pagas
- **~3.000 respostas NPS**
- **3 testes A/B** simulados

### Período de Análise
Janeiro/2023 a Janeiro/2024 (13 meses)

## Arquitetura de Dados

### Modelo Dimensional

```
                    ┌─────────────┐
                    │    users    │
                    │   (DIM)     │
                    └──────┬──────┘
                           │
           ┌───────────────┼───────────────┐
           │               │               │
    ┌──────▼──────┐ ┌──────▼──────┐ ┌──────▼──────┐
    │  sessions   │ │   events    │ │subscriptions│
    │   (FACT)    │ │   (FACT)    │ │   (FACT)    │
    └─────────────┘ └─────────────┘ └─────────────┘
```

### Tabelas Principais

| Tabela | Tipo | Descrição | Registros |
|--------|------|-----------|-----------|
| users | Dimensão | Dados cadastrais dos usuários | ~10.000 |
| sessions | Fato | Sessões de uso da plataforma | ~500.000 |
| events | Fato | Eventos de comportamento | ~1.500.000 |
| subscriptions | Fato | Assinaturas e pagamentos | ~4.000 |
| funnel_events | Fato | Eventos do funil de conversão | ~50.000 |
| nps_responses | Fato | Respostas da pesquisa NPS | ~3.000 |
| ab_tests | Dimensão | Configuração de testes A/B | 3 |
| ab_test_assignments | Fato | Atribuições de variantes | ~15.000 |

## KPIs e Métricas

### Métricas de Engajamento
- **DAU** (Daily Active Users): Usuários únicos por dia
- **WAU** (Weekly Active Users): Usuários únicos por semana
- **MAU** (Monthly Active Users): Usuários únicos por mês
- **Stickiness**: DAU/MAU ratio (engajamento relativo)
- **Sessions/User**: Média de sessões por usuário
- **Time on Platform**: Tempo médio na plataforma

### Métricas de Conversão
- **Conversion Rate**: % de usuários que convertem para pago
- **Funnel Drop-off**: Abandono em cada etapa do funil
- **Time to Value**: Tempo até primeira ação de valor
- **Activation Rate**: % que completam ativação

### Métricas de Retenção
- **D1/D7/D30 Retention**: Retenção por período
- **Churn Rate**: Taxa de cancelamento
- **Cohort Retention**: Retenção por coorte de cadastro

### Métricas de Negócio
- **MRR** (Monthly Recurring Revenue): Receita recorrente mensal
- **ARPU** (Average Revenue Per User): Receita média por usuário
- **LTV** (Lifetime Value): Valor do tempo de vida do cliente
- **NPS** (Net Promoter Score): Índice de satisfação

## Análises Realizadas

### 1. Análise Exploratória (EDA)
- Distribuição de usuários por segmento
- Padrões de uso por dispositivo e horário
- Correlações entre métricas
- Identificação de outliers

### 2. Análise de Cohort
- Matriz de retenção mensal
- Comparação entre cohorts
- LTV por cohort
- Identificação de melhores/piores cohorts

### 3. Análise de Funil
- Taxas de conversão por etapa
- Pontos de maior drop-off
- Tempo médio entre etapas
- Segmentação por canal/tipo de usuário

### 4. Análise de Testes A/B
- Cálculo de significância estatística
- Poder estatístico e tamanho de amostra
- Intervalos de confiança
- Segmentação de resultados

### 5. Análise Estatística
- Testes de hipótese (t-test, chi-quadrado)
- Regressão logística para previsão de conversão
- Intervalos de confiança para métricas
- Análise de sobrevivência simplificada

## Stack Tecnológico

### Linguagens e Ferramentas
- **SQL**: PostgreSQL (queries complexas, CTEs, window functions)
- **Python**: Pandas, NumPy, Matplotlib, Seaborn, SciPy, Scikit-learn
- **Visualização**: Power BI, Metabase, Plotly

### Técnicas Utilizadas
- Common Table Expressions (CTEs)
- Window Functions
- JSONB para dados flexíveis
- Testes estatísticos
- Machine Learning (Regressão Logística)

## Estrutura de Entrega

```
JusAnalytics/
├── data/
│   ├── raw/                    # Dados brutos (CSVs)
│   ├── processed/              # Dados processados
│   └── data_dictionary.md      # Documentação dos dados
├── sql/
│   ├── 01_create_tables.sql    # DDL das tabelas
│   ├── 02_kpis_queries.sql     # Queries de KPIs
│   ├── 03_cohort_analysis.sql  # Análise de cohort
│   ├── 04_funnel_analysis.sql  # Análise de funil
│   └── 05_ab_test_analysis.sql # Análise de teste A/B
├── python/
│   ├── 01_data_generation.py   # Geração de dados
│   ├── 02_exploratory_analysis.ipynb
│   ├── 03_statistical_analysis.ipynb
│   └── 04_ab_test_simulation.ipynb
├── dashboards/
│   ├── powerbi/                # Arquivo .pbix
│   └── metabase/               # Queries para Metabase
└── docs/
    ├── projeto_overview.md     # Este documento
    └── insights_report.md      # Relatório de insights
```

## Como Executar

### 1. Gerar Dados
```bash
cd python
python 01_data_generation.py
```

### 2. Criar Tabelas no PostgreSQL
```bash
psql -U postgres -d jusanalytics -f sql/01_create_tables.sql
```

### 3. Executar Análises
Abrir os notebooks Jupyter na pasta `python/`

### 4. Configurar Dashboards
Importar queries do arquivo `dashboards/metabase/queries.sql`

## Competências Demonstradas

| Competência | Como é demonstrada |
|-------------|-------------------|
| SQL Avançado | CTEs, window functions, subqueries correlacionadas |
| Estatística | Testes de hipótese, intervalos de confiança, regressão |
| Python | Pandas, visualização, análise estatística |
| Product Sense | Definição de KPIs, funil, cohort, NPS |
| Data Visualization | Dashboards interativos, storytelling |
| Business Acumen | Insights acionáveis, recomendações |

## Próximos Passos

1. **Automatização**: Implementar pipeline ETL com Airflow
2. **ML Avançado**: Modelo de previsão de churn
3. **Real-time**: Dashboard com dados em tempo real
4. **Experimentação**: Framework completo de testes A/B

---

*Projeto desenvolvido para demonstração de competências em Product Analytics*
