-- =============================================================================
-- JusAnalytics - Criação de Tabelas
-- =============================================================================
-- Autor: JusAnalytics Team
-- Data: Janeiro 2024
-- Descrição: Script DDL para criação das tabelas do data warehouse
-- =============================================================================

-- Criar schema
CREATE SCHEMA IF NOT EXISTS jusanalytics;
SET search_path TO jusanalytics;

-- =============================================================================
-- TABELA: users
-- Descrição: Armazena informações dos usuários da plataforma
-- =============================================================================

DROP TABLE IF EXISTS users CASCADE;
CREATE TABLE users (
    user_id UUID PRIMARY KEY,
    created_at TIMESTAMP NOT NULL,
    email VARCHAR(255) NOT NULL,
    user_type VARCHAR(50) NOT NULL,
    plan_type VARCHAR(50) NOT NULL,
    acquisition_source VARCHAR(100),
    state VARCHAR(2),
    is_active BOOLEAN DEFAULT TRUE,

    -- Constraints
    CONSTRAINT chk_user_type CHECK (user_type IN ('advogado', 'estudante', 'empresa', 'outros')),
    CONSTRAINT chk_plan_type CHECK (plan_type IN ('free', 'basic', 'premium', 'enterprise')),
    CONSTRAINT chk_acquisition_source CHECK (acquisition_source IN ('organic', 'paid_search', 'referral', 'social', 'email'))
);

-- Índices para users
CREATE INDEX idx_users_created_at ON users(created_at);
CREATE INDEX idx_users_user_type ON users(user_type);
CREATE INDEX idx_users_plan_type ON users(plan_type);
CREATE INDEX idx_users_acquisition_source ON users(acquisition_source);
CREATE INDEX idx_users_state ON users(state);
CREATE INDEX idx_users_is_active ON users(is_active);


-- =============================================================================
-- TABELA: sessions
-- Descrição: Registra cada sessão de acesso à plataforma
-- =============================================================================

DROP TABLE IF EXISTS sessions CASCADE;
CREATE TABLE sessions (
    session_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    session_start TIMESTAMP NOT NULL,
    session_end TIMESTAMP,
    device_type VARCHAR(50),
    browser VARCHAR(50),
    pages_viewed INTEGER DEFAULT 0,

    -- Constraints
    CONSTRAINT chk_device_type CHECK (device_type IN ('desktop', 'mobile', 'tablet')),
    CONSTRAINT chk_session_duration CHECK (session_end IS NULL OR session_end >= session_start)
);

-- Índices para sessions
CREATE INDEX idx_sessions_user_id ON sessions(user_id);
CREATE INDEX idx_sessions_start ON sessions(session_start);
CREATE INDEX idx_sessions_device_type ON sessions(device_type);


-- =============================================================================
-- TABELA: events
-- Descrição: Rastreia todas as ações realizadas pelos usuários
-- =============================================================================

DROP TABLE IF EXISTS events CASCADE;
CREATE TABLE events (
    event_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    session_id UUID REFERENCES sessions(session_id),
    event_timestamp TIMESTAMP NOT NULL,
    event_type VARCHAR(100) NOT NULL,
    event_properties JSONB,

    -- Constraints
    CONSTRAINT chk_event_type CHECK (event_type IN (
        'page_view', 'search_query', 'search_result_click', 'process_view',
        'process_save', 'document_download', 'alert_create', 'alert_triggered',
        'subscription_start', 'subscription_cancel', 'payment_success', 'nps_response'
    ))
);

-- Índices para events
CREATE INDEX idx_events_user_id ON events(user_id);
CREATE INDEX idx_events_session_id ON events(session_id);
CREATE INDEX idx_events_timestamp ON events(event_timestamp);
CREATE INDEX idx_events_type ON events(event_type);
CREATE INDEX idx_events_properties ON events USING GIN(event_properties);


-- =============================================================================
-- TABELA: subscriptions
-- Descrição: Controla as assinaturas dos usuários
-- =============================================================================

DROP TABLE IF EXISTS subscriptions CASCADE;
CREATE TABLE subscriptions (
    subscription_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    plan_type VARCHAR(50) NOT NULL,
    price_monthly DECIMAL(10, 2) NOT NULL,
    started_at TIMESTAMP NOT NULL,
    ended_at TIMESTAMP,
    status VARCHAR(50) NOT NULL,
    cancellation_reason VARCHAR(255),

    -- Constraints
    CONSTRAINT chk_sub_plan_type CHECK (plan_type IN ('basic', 'premium', 'enterprise')),
    CONSTRAINT chk_sub_status CHECK (status IN ('active', 'cancelled', 'expired')),
    CONSTRAINT chk_sub_dates CHECK (ended_at IS NULL OR ended_at >= started_at)
);

-- Índices para subscriptions
CREATE INDEX idx_subscriptions_user_id ON subscriptions(user_id);
CREATE INDEX idx_subscriptions_started_at ON subscriptions(started_at);
CREATE INDEX idx_subscriptions_status ON subscriptions(status);
CREATE INDEX idx_subscriptions_plan_type ON subscriptions(plan_type);


-- =============================================================================
-- TABELA: nps_responses
-- Descrição: Armazena respostas das pesquisas de NPS
-- =============================================================================

DROP TABLE IF EXISTS nps_responses CASCADE;
CREATE TABLE nps_responses (
    response_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    score INTEGER NOT NULL,
    feedback TEXT,
    submitted_at TIMESTAMP NOT NULL,

    -- Constraints
    CONSTRAINT chk_nps_score CHECK (score >= 0 AND score <= 10)
);

-- Índices para nps_responses
CREATE INDEX idx_nps_user_id ON nps_responses(user_id);
CREATE INDEX idx_nps_submitted_at ON nps_responses(submitted_at);
CREATE INDEX idx_nps_score ON nps_responses(score);


-- =============================================================================
-- TABELA: ab_tests
-- Descrição: Configuração dos testes A/B realizados
-- =============================================================================

DROP TABLE IF EXISTS ab_tests CASCADE;
CREATE TABLE ab_tests (
    test_id UUID PRIMARY KEY,
    test_name VARCHAR(255) NOT NULL,
    description TEXT,
    started_at TIMESTAMP NOT NULL,
    ended_at TIMESTAMP,
    status VARCHAR(50) NOT NULL,

    -- Constraints
    CONSTRAINT chk_test_status CHECK (status IN ('running', 'completed', 'stopped'))
);

-- Índices para ab_tests
CREATE INDEX idx_ab_tests_status ON ab_tests(status);
CREATE INDEX idx_ab_tests_started_at ON ab_tests(started_at);


-- =============================================================================
-- TABELA: ab_test_assignments
-- Descrição: Registra qual variante cada usuário recebeu em cada teste
-- =============================================================================

DROP TABLE IF EXISTS ab_test_assignments CASCADE;
CREATE TABLE ab_test_assignments (
    assignment_id UUID PRIMARY KEY,
    test_id UUID NOT NULL REFERENCES ab_tests(test_id),
    user_id UUID NOT NULL REFERENCES users(user_id),
    variant VARCHAR(50) NOT NULL,
    assigned_at TIMESTAMP NOT NULL,

    -- Constraints
    CONSTRAINT chk_variant CHECK (variant IN ('control', 'treatment')),
    CONSTRAINT uk_test_user UNIQUE (test_id, user_id)
);

-- Índices para ab_test_assignments
CREATE INDEX idx_ab_assignments_test_id ON ab_test_assignments(test_id);
CREATE INDEX idx_ab_assignments_user_id ON ab_test_assignments(user_id);
CREATE INDEX idx_ab_assignments_variant ON ab_test_assignments(variant);


-- =============================================================================
-- TABELA: funnel_events
-- Descrição: Rastreia a progressão dos usuários pelo funil de conversão
-- =============================================================================

DROP TABLE IF EXISTS funnel_events CASCADE;
CREATE TABLE funnel_events (
    funnel_event_id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(user_id),
    funnel_step VARCHAR(100) NOT NULL,
    completed_at TIMESTAMP NOT NULL,

    -- Constraints
    CONSTRAINT chk_funnel_step CHECK (funnel_step IN (
        'visit', 'signup', 'activation', 'engagement', 'conversion', 'retention'
    ))
);

-- Índices para funnel_events
CREATE INDEX idx_funnel_user_id ON funnel_events(user_id);
CREATE INDEX idx_funnel_step ON funnel_events(funnel_step);
CREATE INDEX idx_funnel_completed_at ON funnel_events(completed_at);


-- =============================================================================
-- VIEWS AUXILIARES
-- =============================================================================

-- View: Resumo diário de usuários ativos
CREATE OR REPLACE VIEW vw_daily_active_users AS
SELECT
    DATE(session_start) AS date,
    COUNT(DISTINCT user_id) AS dau,
    COUNT(DISTINCT session_id) AS total_sessions,
    AVG(pages_viewed) AS avg_pages_per_session
FROM sessions
GROUP BY DATE(session_start);


-- View: Métricas de usuário
CREATE OR REPLACE VIEW vw_user_metrics AS
SELECT
    u.user_id,
    u.created_at,
    u.user_type,
    u.plan_type,
    u.is_active,
    COUNT(DISTINCT s.session_id) AS total_sessions,
    SUM(s.pages_viewed) AS total_pages_viewed,
    MAX(s.session_start) AS last_session,
    COUNT(DISTINCT DATE(s.session_start)) AS active_days
FROM users u
LEFT JOIN sessions s ON u.user_id = s.user_id
GROUP BY u.user_id, u.created_at, u.user_type, u.plan_type, u.is_active;


-- View: Funil de conversão
CREATE OR REPLACE VIEW vw_conversion_funnel AS
WITH funnel_counts AS (
    SELECT
        funnel_step,
        COUNT(DISTINCT user_id) AS users
    FROM funnel_events
    GROUP BY funnel_step
)
SELECT
    funnel_step,
    users,
    FIRST_VALUE(users) OVER (ORDER BY
        CASE funnel_step
            WHEN 'visit' THEN 1
            WHEN 'signup' THEN 2
            WHEN 'activation' THEN 3
            WHEN 'engagement' THEN 4
            WHEN 'conversion' THEN 5
            WHEN 'retention' THEN 6
        END
    ) AS initial_users,
    ROUND(100.0 * users / FIRST_VALUE(users) OVER (ORDER BY
        CASE funnel_step
            WHEN 'visit' THEN 1
            WHEN 'signup' THEN 2
            WHEN 'activation' THEN 3
            WHEN 'engagement' THEN 4
            WHEN 'conversion' THEN 5
            WHEN 'retention' THEN 6
        END
    ), 2) AS conversion_rate
FROM funnel_counts
ORDER BY
    CASE funnel_step
        WHEN 'visit' THEN 1
        WHEN 'signup' THEN 2
        WHEN 'activation' THEN 3
        WHEN 'engagement' THEN 4
        WHEN 'conversion' THEN 5
        WHEN 'retention' THEN 6
    END;


-- =============================================================================
-- COMENTÁRIOS NAS TABELAS
-- =============================================================================

COMMENT ON TABLE users IS 'Tabela de usuários da plataforma JusAnalytics';
COMMENT ON TABLE sessions IS 'Sessões de uso da plataforma';
COMMENT ON TABLE events IS 'Eventos de comportamento do usuário';
COMMENT ON TABLE subscriptions IS 'Assinaturas e planos dos usuários';
COMMENT ON TABLE nps_responses IS 'Respostas da pesquisa NPS';
COMMENT ON TABLE ab_tests IS 'Configuração de testes A/B';
COMMENT ON TABLE ab_test_assignments IS 'Atribuição de usuários a variantes de teste';
COMMENT ON TABLE funnel_events IS 'Eventos do funil de conversão';


-- =============================================================================
-- FIM DO SCRIPT
-- =============================================================================

-- Verificação final
SELECT 'Tabelas criadas com sucesso!' AS status;

SELECT
    table_name,
    (SELECT COUNT(*) FROM information_schema.columns WHERE table_name = t.table_name) AS num_columns
FROM information_schema.tables t
WHERE table_schema = 'jusanalytics'
ORDER BY table_name;
