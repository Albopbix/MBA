# 📊 JusAnalytics - Dashboard de Análise de Processos Jurídicos

> Projeto de Product Analytics demonstrando análise de dados de uma plataforma jurídica digital

[![SQL](https://img.shields.io/badge/SQL-PostgreSQL-blue)](https://www.postgresql.org/)
[![Python](https://img.shields.io/badge/Python-3.9+-green)](https://www.python.org/)
[![License](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)

## 🎯 Sobre o Projeto

JusAnalytics é um projeto completo de **Product Analytics** que simula a análise de uma plataforma jurídica. O projeto demonstra competências essenciais para análise de dados de produto:

- **SQL Avançado**: CTEs, window functions, queries complexas
- **Análise Estatística**: Testes de hipótese, intervalos de confiança
- **Visualização de Dados**: Dashboards interativos, storytelling
- **Product Sense**: Definição e acompanhamento de KPIs, análise de funil, cohort

## 📈 KPIs e Métricas Analisados

### Métricas de Engajamento
- DAU/WAU/MAU (Daily/Weekly/Monthly Active Users)
- Stickiness (DAU/MAU ratio)
- Sessões por usuário
- Tempo médio na plataforma

### Métricas de Conversão
- Taxa de conversão do funil (Visita → Cadastro → Ativação → Pagamento)
- Feature adoption rate
- Time to value

### Métricas de Retenção
- Retention Rate (D1, D7, D30)
- Churn Rate
- Cohort Analysis

### Métricas de Negócio
- MRR (Monthly Recurring Revenue)
- LTV (Lifetime Value)
- NPS (Net Promoter Score)

## 🏗️ Estrutura do Projeto

```
JusAnalytics/
├── 📁 data/
│   ├── raw/                    # Dados brutos simulados
│   ├── processed/              # Dados tratados
│   └── data_dictionary.md      # Dicionário de dados
│
├── 📁 sql/
│   ├── 01_create_tables.sql    # Criação das tabelas
│   ├── 02_kpis_queries.sql     # Queries de KPIs
│   ├── 03_cohort_analysis.sql  # Análise de cohort
│   ├── 04_funnel_analysis.sql  # Análise de funil
│   └── 05_ab_test_analysis.sql # Análise de teste A/B
│
├── 📁 python/
│   ├── 01_data_generation.py   # Geração de dados simulados
│   ├── 02_exploratory_analysis.ipynb  # Análise exploratória
│   ├── 03_statistical_analysis.ipynb  # Análise estatística
│   └── 04_ab_test_simulation.ipynb    # Simulação teste A/B
│
├── 📁 dashboards/
│   ├── powerbi/                # Arquivo .pbix
│   └── metabase/               # Queries para Metabase
│
├── 📁 docs/
│   ├── projeto_overview.md     # Visão geral
│   └── insights_report.md      # Relatório de insights
│
└── README.md
```

## 🚀 Como Executar

### Pré-requisitos

- Python 3.9+
- PostgreSQL 12+
- Jupyter Notebook

### 1. Clone o repositório

```bash
git clone https://github.com/seu-usuario/jusanalytics.git
cd jusanalytics
```

### 2. Instale as dependências

```bash
pip install pandas numpy matplotlib seaborn scipy scikit-learn jupyter
```

### 3. Gere os dados simulados

```bash
cd python
python 01_data_generation.py
```

### 4. Configure o banco de dados (opcional)

```bash
# Criar database
createdb jusanalytics

# Criar tabelas
psql -d jusanalytics -f sql/01_create_tables.sql

# Importar dados (se necessário)
# Os CSVs estão em data/raw/
```

### 5. Execute os notebooks

```bash
jupyter notebook
```

Abra os notebooks na pasta `python/` para explorar as análises.

## 📊 Principais Análises

### 1. Análise Exploratória
- Distribuição de usuários por segmento
- Padrões de uso por dispositivo e horário
- Correlações entre métricas

### 2. Análise de Funil
- Taxas de conversão por etapa
- Pontos de maior drop-off
- Segmentação por canal

### 3. Análise de Cohort
- Matriz de retenção mensal
- Comparação entre cohorts
- LTV por cohort

### 4. Testes A/B
- Cálculo de significância estatística
- Poder estatístico e tamanho de amostra
- Simulações de cenários

## 💡 Principais Insights

1. **Empresas são o segmento mais valioso** - 62% de conversão vs 40% média
2. **Maior gargalo no funil está na ativação** - 29% de drop-off
3. **Referral é o canal mais eficiente** - 52% de conversão
4. **NPS de +32** - Indica boa satisfação, com espaço para melhoria
5. **LTV:CAC de 8x** - Unit economics muito saudável

## 🛠️ Tecnologias Utilizadas

- **SQL**: PostgreSQL com CTEs, window functions, JSONB
- **Python**: Pandas, NumPy, Matplotlib, Seaborn, SciPy, Scikit-learn
- **Visualização**: Power BI, Metabase, Plotly
- **Estatística**: Testes t, chi-quadrado, regressão logística

## 📚 Documentação

- [Dicionário de Dados](data/data_dictionary.md)
- [Visão Geral do Projeto](docs/projeto_overview.md)
- [Relatório de Insights](docs/insights_report.md)

## 🎓 Competências Demonstradas

| Área | Competências |
|------|-------------|
| **SQL** | CTEs, window functions, subqueries, joins complexos |
| **Estatística** | Testes de hipótese, intervalos de confiança, regressão |
| **Python** | Pandas, visualização, análise estatística |
| **Product** | Definição de KPIs, funil, cohort, NPS, testes A/B |
| **Visualização** | Dashboards, storytelling com dados |
| **Negócio** | Insights acionáveis, recomendações estratégicas |

## 📝 Licença

Este projeto está sob a licença MIT. Veja o arquivo [LICENSE](LICENSE) para mais detalhes.

## 👤 Autor

Desenvolvido para demonstração de competências em Product Analytics.

---

⭐ Se este projeto foi útil para você, considere dar uma estrela!
