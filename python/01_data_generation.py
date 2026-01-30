"""
JusAnalytics - Script de Geração de Dados Simulados
====================================================

Este script gera dados sintéticos realistas para simular uma plataforma jurídica,
incluindo usuários, sessões, eventos, assinaturas e testes A/B.

Autor: JusAnalytics Team
Data: Janeiro 2024
"""

import pandas as pd
import numpy as np
from datetime import datetime, timedelta
import uuid
import json
import os
from typing import List, Dict, Tuple
import random

# Configuração de seed para reprodutibilidade
np.random.seed(42)
random.seed(42)

# =============================================================================
# CONFIGURAÇÕES GLOBAIS
# =============================================================================

CONFIG = {
    'num_users': 10000,
    'start_date': datetime(2023, 1, 1),
    'end_date': datetime(2024, 1, 31),
    'output_dir': '../data/raw'
}

# Distribuições de probabilidade
DISTRIBUTIONS = {
    'user_types': {
        'advogado': 0.45,
        'estudante': 0.30,
        'empresa': 0.15,
        'outros': 0.10
    },
    'plan_types': {
        'free': 0.60,
        'basic': 0.25,
        'premium': 0.12,
        'enterprise': 0.03
    },
    'acquisition_sources': {
        'organic': 0.35,
        'paid_search': 0.25,
        'referral': 0.20,
        'social': 0.15,
        'email': 0.05
    },
    'states': {
        'SP': 0.30, 'RJ': 0.15, 'MG': 0.12, 'RS': 0.08, 'PR': 0.07,
        'BA': 0.06, 'SC': 0.05, 'GO': 0.04, 'PE': 0.04, 'CE': 0.03,
        'DF': 0.03, 'ES': 0.03
    },
    'device_types': {
        'desktop': 0.55,
        'mobile': 0.40,
        'tablet': 0.05
    },
    'browsers': {
        'Chrome': 0.65,
        'Safari': 0.20,
        'Firefox': 0.10,
        'Edge': 0.05
    }
}

# Preços dos planos
PLAN_PRICES = {
    'free': 0.00,
    'basic': 49.90,
    'premium': 99.90,
    'enterprise': 299.90
}

# Tipos de eventos e suas probabilidades por tipo de usuário
EVENT_TYPES = {
    'page_view': 0.30,
    'search_query': 0.25,
    'search_result_click': 0.15,
    'process_view': 0.12,
    'process_save': 0.05,
    'document_download': 0.05,
    'alert_create': 0.03,
    'alert_triggered': 0.02,
    'subscription_start': 0.01,
    'payment_success': 0.01,
    'nps_response': 0.01
}


# =============================================================================
# FUNÇÕES AUXILIARES
# =============================================================================

def generate_uuid() -> str:
    """Gera um UUID v4 único."""
    return str(uuid.uuid4())


def weighted_choice(choices: Dict[str, float]) -> str:
    """Escolhe um item baseado em pesos de probabilidade."""
    items = list(choices.keys())
    weights = list(choices.values())
    return np.random.choice(items, p=weights)


def random_date(start: datetime, end: datetime) -> datetime:
    """Gera uma data aleatória entre duas datas."""
    delta = end - start
    random_days = random.randint(0, delta.days)
    random_seconds = random.randint(0, 86400)
    return start + timedelta(days=random_days, seconds=random_seconds)


def generate_email(user_type: str, index: int) -> str:
    """Gera um email realista baseado no tipo de usuário."""
    domains = {
        'advogado': ['advocacia.com.br', 'escritorio.adv.br', 'juridico.com'],
        'estudante': ['gmail.com', 'hotmail.com', 'outlook.com', 'universitario.edu.br'],
        'empresa': ['empresa.com.br', 'corporativo.com', 'business.com.br'],
        'outros': ['gmail.com', 'hotmail.com', 'yahoo.com.br']
    }

    prefixes = ['user', 'contato', 'info', 'admin', 'juridico', 'legal']
    prefix = random.choice(prefixes)
    domain = random.choice(domains.get(user_type, domains['outros']))

    return f"{prefix}{index}@{domain}"


# =============================================================================
# GERAÇÃO DE DADOS
# =============================================================================

def generate_users(num_users: int, start_date: datetime, end_date: datetime) -> pd.DataFrame:
    """
    Gera dados de usuários com distribuições realistas.

    Args:
        num_users: Número de usuários a gerar
        start_date: Data inicial para criação de contas
        end_date: Data final para criação de contas

    Returns:
        DataFrame com dados dos usuários
    """
    print(f"Gerando {num_users} usuários...")

    users = []
    for i in range(num_users):
        user_type = weighted_choice(DISTRIBUTIONS['user_types'])

        # Premium users têm maior probabilidade de planos pagos
        if user_type == 'empresa':
            plan_weights = {'free': 0.20, 'basic': 0.30, 'premium': 0.35, 'enterprise': 0.15}
        elif user_type == 'advogado':
            plan_weights = {'free': 0.40, 'basic': 0.35, 'premium': 0.20, 'enterprise': 0.05}
        else:
            plan_weights = DISTRIBUTIONS['plan_types']

        created_at = random_date(start_date, end_date)

        # Churn é mais provável para usuários mais antigos
        days_since_creation = (end_date - created_at).days
        churn_probability = min(0.3, days_since_creation / 1000)
        is_active = np.random.random() > churn_probability

        users.append({
            'user_id': generate_uuid(),
            'created_at': created_at,
            'email': generate_email(user_type, i),
            'user_type': user_type,
            'plan_type': weighted_choice(plan_weights),
            'acquisition_source': weighted_choice(DISTRIBUTIONS['acquisition_sources']),
            'state': weighted_choice(DISTRIBUTIONS['states']),
            'is_active': is_active
        })

    df = pd.DataFrame(users)
    print(f"✓ {len(df)} usuários gerados")
    return df


def generate_sessions(users_df: pd.DataFrame, end_date: datetime) -> pd.DataFrame:
    """
    Gera sessões para cada usuário baseado em seu nível de engajamento.

    Args:
        users_df: DataFrame de usuários
        end_date: Data final para geração de sessões

    Returns:
        DataFrame com dados das sessões
    """
    print("Gerando sessões...")

    sessions = []

    # Número médio de sessões por tipo de plano
    sessions_by_plan = {
        'free': (5, 30),      # min, max sessions
        'basic': (20, 80),
        'premium': (50, 150),
        'enterprise': (100, 300)
    }

    for _, user in users_df.iterrows():
        min_sessions, max_sessions = sessions_by_plan[user['plan_type']]

        # Ajuste pelo tempo desde criação
        days_active = (end_date - user['created_at']).days
        max_possible = min(max_sessions, days_active * 2)

        if max_possible < min_sessions:
            num_sessions = max(1, max_possible)
        else:
            num_sessions = np.random.randint(min_sessions, max_possible + 1)

        # Usuários inativos têm menos sessões recentes
        if not user['is_active']:
            num_sessions = int(num_sessions * 0.3)

        for _ in range(num_sessions):
            session_start = random_date(user['created_at'], end_date)

            # Duração da sessão (em minutos) - distribuição log-normal
            duration_minutes = int(np.random.lognormal(3, 1))
            duration_minutes = min(duration_minutes, 180)  # Cap em 3 horas

            session_end = session_start + timedelta(minutes=duration_minutes)

            # Páginas visualizadas correlacionadas com duração
            pages_viewed = max(1, int(duration_minutes / 3) + np.random.randint(-2, 5))

            sessions.append({
                'session_id': generate_uuid(),
                'user_id': user['user_id'],
                'session_start': session_start,
                'session_end': session_end,
                'device_type': weighted_choice(DISTRIBUTIONS['device_types']),
                'browser': weighted_choice(DISTRIBUTIONS['browsers']),
                'pages_viewed': pages_viewed
            })

    df = pd.DataFrame(sessions)
    print(f"✓ {len(df)} sessões geradas")
    return df


def generate_events(sessions_df: pd.DataFrame, users_df: pd.DataFrame) -> pd.DataFrame:
    """
    Gera eventos de usuário dentro das sessões.

    Args:
        sessions_df: DataFrame de sessões
        users_df: DataFrame de usuários

    Returns:
        DataFrame com dados dos eventos
    """
    print("Gerando eventos...")

    events = []
    user_plans = users_df.set_index('user_id')['plan_type'].to_dict()

    for _, session in sessions_df.iterrows():
        num_events = session['pages_viewed'] + np.random.randint(0, 5)

        user_plan = user_plans.get(session['user_id'], 'free')

        # Ajustar probabilidades de eventos por tipo de plano
        event_weights = EVENT_TYPES.copy()
        if user_plan in ['premium', 'enterprise']:
            event_weights['document_download'] *= 2
            event_weights['alert_create'] *= 2

        # Normalizar pesos
        total = sum(event_weights.values())
        event_weights = {k: v/total for k, v in event_weights.items()}

        session_duration = (session['session_end'] - session['session_start']).seconds

        for i in range(num_events):
            # Distribuir eventos ao longo da sessão
            event_offset = int((i / num_events) * session_duration)
            event_timestamp = session['session_start'] + timedelta(seconds=event_offset)

            event_type = weighted_choice(event_weights)

            # Gerar propriedades do evento
            properties = generate_event_properties(event_type)

            events.append({
                'event_id': generate_uuid(),
                'user_id': session['user_id'],
                'session_id': session['session_id'],
                'event_timestamp': event_timestamp,
                'event_type': event_type,
                'event_properties': json.dumps(properties)
            })

    df = pd.DataFrame(events)
    print(f"✓ {len(df)} eventos gerados")
    return df


def generate_event_properties(event_type: str) -> Dict:
    """Gera propriedades específicas para cada tipo de evento."""

    tribunais = ['TJSP', 'TJRJ', 'TJMG', 'TRF1', 'TRF2', 'TRF3', 'STJ', 'STF']
    areas = ['civil', 'criminal', 'trabalhista', 'tributario', 'administrativo']

    if event_type == 'search_query':
        return {
            'query': f"processo {random.randint(1000000, 9999999)}",
            'area': random.choice(areas),
            'results_count': random.randint(0, 500)
        }
    elif event_type == 'process_view':
        return {
            'processo_id': str(random.randint(1000000, 9999999)),
            'tribunal': random.choice(tribunais),
            'area': random.choice(areas)
        }
    elif event_type == 'document_download':
        return {
            'documento_tipo': random.choice(['sentenca', 'acordao', 'peticao', 'despacho']),
            'formato': random.choice(['pdf', 'doc', 'txt'])
        }
    elif event_type == 'nps_response':
        return {
            'score': random.randint(0, 10),
            'has_feedback': random.choice([True, False])
        }
    else:
        return {}


def generate_subscriptions(users_df: pd.DataFrame, end_date: datetime) -> pd.DataFrame:
    """
    Gera histórico de assinaturas para usuários com planos pagos.

    Args:
        users_df: DataFrame de usuários
        end_date: Data final

    Returns:
        DataFrame com dados das assinaturas
    """
    print("Gerando assinaturas...")

    subscriptions = []
    cancellation_reasons = ['price', 'not_using', 'competitor', 'features', 'support', 'other']

    paid_users = users_df[users_df['plan_type'] != 'free']

    for _, user in paid_users.iterrows():
        # Data de início é após a criação do usuário
        days_after_creation = random.randint(1, 14)
        started_at = user['created_at'] + timedelta(days=days_after_creation)

        # Status baseado em se o usuário está ativo
        if user['is_active']:
            status = 'active'
            ended_at = None
            cancellation_reason = None
        else:
            status = 'cancelled'
            # Cancelamento aconteceu em algum momento antes de end_date
            days_until_cancel = random.randint(30, (end_date - started_at).days)
            ended_at = started_at + timedelta(days=days_until_cancel)
            cancellation_reason = random.choice(cancellation_reasons)

        subscriptions.append({
            'subscription_id': generate_uuid(),
            'user_id': user['user_id'],
            'plan_type': user['plan_type'],
            'price_monthly': PLAN_PRICES[user['plan_type']],
            'started_at': started_at,
            'ended_at': ended_at,
            'status': status,
            'cancellation_reason': cancellation_reason
        })

    df = pd.DataFrame(subscriptions)
    print(f"✓ {len(df)} assinaturas geradas")
    return df


def generate_nps_responses(users_df: pd.DataFrame, end_date: datetime) -> pd.DataFrame:
    """
    Gera respostas NPS para uma amostra de usuários.

    Args:
        users_df: DataFrame de usuários
        end_date: Data final

    Returns:
        DataFrame com respostas NPS
    """
    print("Gerando respostas NPS...")

    # 30% dos usuários responderam NPS
    respondents = users_df.sample(frac=0.30)

    nps_responses = []

    feedbacks_positive = [
        "Excelente plataforma para acompanhamento de processos!",
        "Muito útil para meu trabalho diário.",
        "Interface intuitiva e busca eficiente.",
        "Recomendo para todos os colegas.",
        "Alertas de movimentação são ótimos!"
    ]

    feedbacks_negative = [
        "Preço poderia ser mais acessível.",
        "Às vezes a busca é lenta.",
        "Faltam alguns tribunais.",
        "Interface poderia ser mais moderna.",
        "Suporte demora para responder."
    ]

    feedbacks_neutral = [
        "Atende às necessidades básicas.",
        "Bom, mas tem espaço para melhorias.",
        "Uso ocasionalmente.",
        ""
    ]

    for _, user in respondents.iterrows():
        # Score baseado no tipo de plano e atividade
        base_score = 7 if user['is_active'] else 5

        if user['plan_type'] == 'premium':
            base_score += 1
        elif user['plan_type'] == 'enterprise':
            base_score += 2
        elif user['plan_type'] == 'free':
            base_score -= 1

        # Adicionar variação
        score = max(0, min(10, base_score + np.random.randint(-3, 4)))

        # Feedback baseado no score
        if score >= 9:
            feedback = random.choice(feedbacks_positive)
        elif score <= 6:
            feedback = random.choice(feedbacks_negative)
        else:
            feedback = random.choice(feedbacks_neutral)

        submitted_at = random_date(user['created_at'] + timedelta(days=30), end_date)

        nps_responses.append({
            'response_id': generate_uuid(),
            'user_id': user['user_id'],
            'score': score,
            'feedback': feedback,
            'submitted_at': submitted_at
        })

    df = pd.DataFrame(nps_responses)
    print(f"✓ {len(df)} respostas NPS geradas")
    return df


def generate_ab_tests(end_date: datetime) -> Tuple[pd.DataFrame, pd.DataFrame]:
    """
    Gera configurações de testes A/B.

    Args:
        end_date: Data final

    Returns:
        Tuple com DataFrames de testes e atribuições
    """
    print("Gerando testes A/B...")

    tests = [
        {
            'test_id': generate_uuid(),
            'test_name': 'new_search_ui_v2',
            'description': 'Teste da nova interface de busca com filtros avançados',
            'started_at': datetime(2023, 6, 1),
            'ended_at': datetime(2023, 7, 31),
            'status': 'completed'
        },
        {
            'test_id': generate_uuid(),
            'test_name': 'pricing_page_redesign',
            'description': 'Redesign da página de preços com comparativo de planos',
            'started_at': datetime(2023, 9, 1),
            'ended_at': datetime(2023, 10, 31),
            'status': 'completed'
        },
        {
            'test_id': generate_uuid(),
            'test_name': 'onboarding_flow_simplified',
            'description': 'Fluxo de onboarding simplificado em 3 passos',
            'started_at': datetime(2023, 11, 1),
            'ended_at': None,
            'status': 'running'
        }
    ]

    tests_df = pd.DataFrame(tests)
    print(f"✓ {len(tests_df)} testes A/B gerados")

    return tests_df


def generate_ab_test_assignments(users_df: pd.DataFrame, tests_df: pd.DataFrame) -> pd.DataFrame:
    """
    Gera atribuições de usuários para testes A/B.

    Args:
        users_df: DataFrame de usuários
        tests_df: DataFrame de testes

    Returns:
        DataFrame com atribuições
    """
    print("Gerando atribuições de teste A/B...")

    assignments = []

    for _, test in tests_df.iterrows():
        # Filtrar usuários que existiam durante o teste
        eligible_users = users_df[users_df['created_at'] <= test['started_at']]

        # 50% dos usuários elegíveis participam do teste
        participants = eligible_users.sample(frac=0.50)

        for _, user in participants.iterrows():
            # Atribuição 50/50 entre controle e tratamento
            variant = 'control' if random.random() < 0.5 else 'treatment'

            assignments.append({
                'assignment_id': generate_uuid(),
                'test_id': test['test_id'],
                'user_id': user['user_id'],
                'variant': variant,
                'assigned_at': test['started_at'] + timedelta(days=random.randint(0, 7))
            })

    df = pd.DataFrame(assignments)
    print(f"✓ {len(df)} atribuições de teste geradas")
    return df


def generate_funnel_events(users_df: pd.DataFrame, sessions_df: pd.DataFrame) -> pd.DataFrame:
    """
    Gera eventos de funil de conversão para cada usuário.

    Args:
        users_df: DataFrame de usuários
        sessions_df: DataFrame de sessões

    Returns:
        DataFrame com eventos de funil
    """
    print("Gerando eventos de funil...")

    funnel_events = []

    # Taxas de conversão entre etapas
    conversion_rates = {
        'visit': 1.00,      # Todos visitam
        'signup': 0.85,     # 85% cadastram
        'activation': 0.60, # 60% ativam
        'engagement': 0.40, # 40% engajam
        'conversion': 0.15, # 15% convertem
        'retention': 0.10   # 10% retêm
    }

    for _, user in users_df.iterrows():
        current_step = None
        step_time = user['created_at']

        for step, rate in conversion_rates.items():
            # Verificar se o usuário passou por esta etapa
            if random.random() <= rate:
                # Ajustar conversão baseado no plano
                if step == 'conversion' and user['plan_type'] == 'free':
                    if random.random() > 0.3:  # 70% dos free não convertem
                        break

                funnel_events.append({
                    'funnel_event_id': generate_uuid(),
                    'user_id': user['user_id'],
                    'funnel_step': step,
                    'completed_at': step_time
                })

                # Incrementar tempo para próxima etapa
                step_time += timedelta(days=random.randint(1, 14))
            else:
                break  # Usuário saiu do funil

    df = pd.DataFrame(funnel_events)
    print(f"✓ {len(df)} eventos de funil gerados")
    return df


# =============================================================================
# EXPORTAÇÃO DOS DADOS
# =============================================================================

def save_data(dataframes: Dict[str, pd.DataFrame], output_dir: str):
    """
    Salva todos os DataFrames em arquivos CSV.

    Args:
        dataframes: Dicionário com nome e DataFrame
        output_dir: Diretório de saída
    """
    print(f"\nSalvando dados em {output_dir}...")

    # Criar diretório se não existir
    os.makedirs(output_dir, exist_ok=True)

    for name, df in dataframes.items():
        filepath = os.path.join(output_dir, f"{name}.csv")
        df.to_csv(filepath, index=False)
        print(f"  ✓ {name}.csv ({len(df)} registros)")

    print("\n✓ Todos os dados foram salvos com sucesso!")


def print_summary(dataframes: Dict[str, pd.DataFrame]):
    """Imprime um resumo dos dados gerados."""

    print("\n" + "="*60)
    print("RESUMO DA GERAÇÃO DE DADOS")
    print("="*60)

    total_records = 0
    for name, df in dataframes.items():
        print(f"  {name}: {len(df):,} registros")
        total_records += len(df)

    print("-"*60)
    print(f"  TOTAL: {total_records:,} registros")
    print("="*60)


# =============================================================================
# MAIN
# =============================================================================

def main():
    """Função principal que orquestra a geração de dados."""

    print("\n" + "="*60)
    print("JusAnalytics - Geração de Dados Simulados")
    print("="*60 + "\n")

    # Gerar dados
    users_df = generate_users(
        CONFIG['num_users'],
        CONFIG['start_date'],
        CONFIG['end_date']
    )

    sessions_df = generate_sessions(users_df, CONFIG['end_date'])
    events_df = generate_events(sessions_df, users_df)
    subscriptions_df = generate_subscriptions(users_df, CONFIG['end_date'])
    nps_df = generate_nps_responses(users_df, CONFIG['end_date'])
    ab_tests_df = generate_ab_tests(CONFIG['end_date'])
    ab_assignments_df = generate_ab_test_assignments(users_df, ab_tests_df)
    funnel_df = generate_funnel_events(users_df, sessions_df)

    # Consolidar DataFrames
    dataframes = {
        'users': users_df,
        'sessions': sessions_df,
        'events': events_df,
        'subscriptions': subscriptions_df,
        'nps_responses': nps_df,
        'ab_tests': ab_tests_df,
        'ab_test_assignments': ab_assignments_df,
        'funnel_events': funnel_df
    }

    # Exibir resumo
    print_summary(dataframes)

    # Salvar dados
    script_dir = os.path.dirname(os.path.abspath(__file__))
    output_dir = os.path.join(script_dir, CONFIG['output_dir'])
    save_data(dataframes, output_dir)

    return dataframes


if __name__ == "__main__":
    dataframes = main()
