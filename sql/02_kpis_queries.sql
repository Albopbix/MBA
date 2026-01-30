-- =============================================================================
-- JusAnalytics - Queries de KPIs
-- =============================================================================
-- Autor: JusAnalytics Team
-- Data: Janeiro 2024
-- Descrição: Queries para cálculo dos principais KPIs de produto
-- =============================================================================

SET search_path TO jusanalytics;

-- =============================================================================
-- 1. MÉTRICAS DE ENGAJAMENTO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1.1 DAU / WAU / MAU (Daily/Weekly/Monthly Active Users)
-- -----------------------------------------------------------------------------

-- DAU - Usuários ativos por dia
SELECT
    DATE(session_start) AS date,
    COUNT(DISTINCT user_id) AS dau
FROM sessions
WHERE session_start >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(session_start)
ORDER BY date DESC;


-- WAU - Usuários ativos na última semana
SELECT
    DATE_TRUNC('week', session_start) AS week_start,
    COUNT(DISTINCT user_id) AS wau
FROM sessions
WHERE session_start >= CURRENT_DATE - INTERVAL '12 weeks'
GROUP BY DATE_TRUNC('week', session_start)
ORDER BY week_start DESC;


-- MAU - Usuários ativos no último mês
SELECT
    DATE_TRUNC('month', session_start) AS month_start,
    COUNT(DISTINCT user_id) AS mau
FROM sessions
WHERE session_start >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY DATE_TRUNC('month', session_start)
ORDER BY month_start DESC;


-- -----------------------------------------------------------------------------
-- 1.2 Stickiness (DAU/MAU Ratio)
-- -----------------------------------------------------------------------------

WITH daily_users AS (
    SELECT
        DATE(session_start) AS date,
        COUNT(DISTINCT user_id) AS dau
    FROM sessions
    WHERE session_start >= CURRENT_DATE - INTERVAL '30 days'
    GROUP BY DATE(session_start)
),
monthly_users AS (
    SELECT COUNT(DISTINCT user_id) AS mau
    FROM sessions
    WHERE session_start >= CURRENT_DATE - INTERVAL '30 days'
)
SELECT
    d.date,
    d.dau,
    m.mau,
    ROUND(100.0 * d.dau / m.mau, 2) AS stickiness_pct
FROM daily_users d
CROSS JOIN monthly_users m
ORDER BY d.date DESC;


-- -----------------------------------------------------------------------------
-- 1.3 Sessões por Usuário
-- -----------------------------------------------------------------------------

SELECT
    DATE_TRUNC('month', session_start) AS month,
    COUNT(DISTINCT user_id) AS unique_users,
    COUNT(*) AS total_sessions,
    ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT user_id), 2) AS sessions_per_user
FROM sessions
GROUP BY DATE_TRUNC('month', session_start)
ORDER BY month DESC;


-- -----------------------------------------------------------------------------
-- 1.4 Tempo Médio de Sessão
-- -----------------------------------------------------------------------------

SELECT
    DATE_TRUNC('month', session_start) AS month,
    COUNT(*) AS total_sessions,
    ROUND(AVG(EXTRACT(EPOCH FROM (session_end - session_start)) / 60), 2) AS avg_session_minutes,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (session_end - session_start)) / 60), 2) AS median_session_minutes
FROM sessions
WHERE session_end IS NOT NULL
GROUP BY DATE_TRUNC('month', session_start)
ORDER BY month DESC;


-- -----------------------------------------------------------------------------
-- 1.5 Páginas por Sessão
-- -----------------------------------------------------------------------------

SELECT
    DATE_TRUNC('month', session_start) AS month,
    ROUND(AVG(pages_viewed), 2) AS avg_pages_per_session,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY pages_viewed), 2) AS median_pages
FROM sessions
GROUP BY DATE_TRUNC('month', session_start)
ORDER BY month DESC;


-- =============================================================================
-- 2. MÉTRICAS DE CONVERSÃO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 2.1 Taxa de Conversão Geral (Free para Pago)
-- -----------------------------------------------------------------------------

WITH user_conversion AS (
    SELECT
        u.user_id,
        u.created_at,
        u.plan_type AS current_plan,
        CASE WHEN u.plan_type != 'free' THEN 1 ELSE 0 END AS is_paid
    FROM users u
)
SELECT
    DATE_TRUNC('month', created_at) AS cohort_month,
    COUNT(*) AS total_users,
    SUM(is_paid) AS paid_users,
    ROUND(100.0 * SUM(is_paid) / COUNT(*), 2) AS conversion_rate_pct
FROM user_conversion
GROUP BY DATE_TRUNC('month', created_at)
ORDER BY cohort_month DESC;


-- -----------------------------------------------------------------------------
-- 2.2 Conversão por Canal de Aquisição
-- -----------------------------------------------------------------------------

SELECT
    acquisition_source,
    COUNT(*) AS total_users,
    SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) AS paid_users,
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM users
GROUP BY acquisition_source
ORDER BY conversion_rate_pct DESC;


-- -----------------------------------------------------------------------------
-- 2.3 Conversão por Tipo de Usuário
-- -----------------------------------------------------------------------------

SELECT
    user_type,
    COUNT(*) AS total_users,
    SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) AS paid_users,
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate_pct
FROM users
GROUP BY user_type
ORDER BY conversion_rate_pct DESC;


-- =============================================================================
-- 3. MÉTRICAS DE RETENÇÃO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 3.1 Retention Rate (D1, D7, D30)
-- -----------------------------------------------------------------------------

WITH user_activity AS (
    SELECT
        u.user_id,
        DATE(u.created_at) AS signup_date,
        MIN(DATE(s.session_start)) AS first_session_date,
        MAX(DATE(s.session_start)) AS last_session_date
    FROM users u
    LEFT JOIN sessions s ON u.user_id = s.user_id
    GROUP BY u.user_id, DATE(u.created_at)
),
retention_calc AS (
    SELECT
        signup_date,
        COUNT(*) AS cohort_size,
        SUM(CASE WHEN last_session_date >= signup_date + INTERVAL '1 day' THEN 1 ELSE 0 END) AS retained_d1,
        SUM(CASE WHEN last_session_date >= signup_date + INTERVAL '7 days' THEN 1 ELSE 0 END) AS retained_d7,
        SUM(CASE WHEN last_session_date >= signup_date + INTERVAL '30 days' THEN 1 ELSE 0 END) AS retained_d30
    FROM user_activity
    GROUP BY signup_date
)
SELECT
    DATE_TRUNC('week', signup_date) AS cohort_week,
    SUM(cohort_size) AS cohort_size,
    ROUND(100.0 * SUM(retained_d1) / SUM(cohort_size), 2) AS retention_d1_pct,
    ROUND(100.0 * SUM(retained_d7) / SUM(cohort_size), 2) AS retention_d7_pct,
    ROUND(100.0 * SUM(retained_d30) / SUM(cohort_size), 2) AS retention_d30_pct
FROM retention_calc
WHERE signup_date <= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE_TRUNC('week', signup_date)
ORDER BY cohort_week DESC;


-- -----------------------------------------------------------------------------
-- 3.2 Churn Rate Mensal
-- -----------------------------------------------------------------------------

WITH monthly_users AS (
    SELECT
        DATE_TRUNC('month', session_start) AS month,
        user_id
    FROM sessions
    GROUP BY DATE_TRUNC('month', session_start), user_id
),
churn_calc AS (
    SELECT
        m1.month AS current_month,
        COUNT(DISTINCT m1.user_id) AS users_this_month,
        COUNT(DISTINCT m2.user_id) AS users_retained,
        COUNT(DISTINCT m1.user_id) - COUNT(DISTINCT m2.user_id) AS users_churned
    FROM monthly_users m1
    LEFT JOIN monthly_users m2
        ON m1.user_id = m2.user_id
        AND m2.month = m1.month + INTERVAL '1 month'
    GROUP BY m1.month
)
SELECT
    current_month,
    users_this_month,
    users_retained,
    users_churned,
    ROUND(100.0 * users_churned / NULLIF(users_this_month, 0), 2) AS churn_rate_pct
FROM churn_calc
WHERE current_month < DATE_TRUNC('month', CURRENT_DATE)
ORDER BY current_month DESC;


-- =============================================================================
-- 4. MÉTRICAS DE NEGÓCIO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 4.1 MRR (Monthly Recurring Revenue)
-- -----------------------------------------------------------------------------

SELECT
    DATE_TRUNC('month', started_at) AS month,
    COUNT(DISTINCT user_id) AS active_subscribers,
    SUM(price_monthly) AS mrr,
    ROUND(AVG(price_monthly), 2) AS arpu
FROM subscriptions
WHERE status = 'active'
    OR (status = 'cancelled' AND ended_at > DATE_TRUNC('month', started_at))
GROUP BY DATE_TRUNC('month', started_at)
ORDER BY month DESC;


-- -----------------------------------------------------------------------------
-- 4.2 LTV Estimado (Lifetime Value)
-- -----------------------------------------------------------------------------

WITH subscription_duration AS (
    SELECT
        plan_type,
        AVG(
            CASE
                WHEN ended_at IS NOT NULL THEN EXTRACT(EPOCH FROM (ended_at - started_at)) / 86400 / 30
                ELSE EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - started_at)) / 86400 / 30
            END
        ) AS avg_lifetime_months,
        AVG(price_monthly) AS avg_price
    FROM subscriptions
    GROUP BY plan_type
)
SELECT
    plan_type,
    ROUND(avg_lifetime_months, 2) AS avg_lifetime_months,
    ROUND(avg_price, 2) AS avg_monthly_price,
    ROUND(avg_lifetime_months * avg_price, 2) AS estimated_ltv
FROM subscription_duration
ORDER BY estimated_ltv DESC;


-- -----------------------------------------------------------------------------
-- 4.3 Revenue por Canal de Aquisição
-- -----------------------------------------------------------------------------

SELECT
    u.acquisition_source,
    COUNT(DISTINCT u.user_id) AS total_users,
    COUNT(DISTINCT s.user_id) AS paying_users,
    ROUND(100.0 * COUNT(DISTINCT s.user_id) / COUNT(DISTINCT u.user_id), 2) AS conversion_rate,
    SUM(s.price_monthly) AS total_mrr,
    ROUND(AVG(s.price_monthly), 2) AS avg_revenue_per_paying_user
FROM users u
LEFT JOIN subscriptions s ON u.user_id = s.user_id AND s.status = 'active'
GROUP BY u.acquisition_source
ORDER BY total_mrr DESC NULLS LAST;


-- =============================================================================
-- 5. NPS (Net Promoter Score)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 5.1 NPS Geral
-- -----------------------------------------------------------------------------

WITH nps_categories AS (
    SELECT
        user_id,
        score,
        CASE
            WHEN score >= 9 THEN 'promoter'
            WHEN score >= 7 THEN 'passive'
            ELSE 'detractor'
        END AS category
    FROM nps_responses
)
SELECT
    COUNT(*) AS total_responses,
    SUM(CASE WHEN category = 'promoter' THEN 1 ELSE 0 END) AS promoters,
    SUM(CASE WHEN category = 'passive' THEN 1 ELSE 0 END) AS passives,
    SUM(CASE WHEN category = 'detractor' THEN 1 ELSE 0 END) AS detractors,
    ROUND(
        100.0 * SUM(CASE WHEN category = 'promoter' THEN 1 ELSE 0 END) / COUNT(*) -
        100.0 * SUM(CASE WHEN category = 'detractor' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS nps_score
FROM nps_categories;


-- -----------------------------------------------------------------------------
-- 5.2 NPS por Plano
-- -----------------------------------------------------------------------------

WITH nps_by_plan AS (
    SELECT
        u.plan_type,
        n.score,
        CASE
            WHEN n.score >= 9 THEN 'promoter'
            WHEN n.score >= 7 THEN 'passive'
            ELSE 'detractor'
        END AS category
    FROM nps_responses n
    JOIN users u ON n.user_id = u.user_id
)
SELECT
    plan_type,
    COUNT(*) AS total_responses,
    ROUND(AVG(score), 2) AS avg_score,
    ROUND(
        100.0 * SUM(CASE WHEN category = 'promoter' THEN 1 ELSE 0 END) / COUNT(*) -
        100.0 * SUM(CASE WHEN category = 'detractor' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS nps_score
FROM nps_by_plan
GROUP BY plan_type
ORDER BY nps_score DESC;


-- -----------------------------------------------------------------------------
-- 5.3 NPS Evolução Mensal
-- -----------------------------------------------------------------------------

WITH monthly_nps AS (
    SELECT
        DATE_TRUNC('month', submitted_at) AS month,
        score,
        CASE
            WHEN score >= 9 THEN 'promoter'
            WHEN score >= 7 THEN 'passive'
            ELSE 'detractor'
        END AS category
    FROM nps_responses
)
SELECT
    month,
    COUNT(*) AS responses,
    ROUND(AVG(score), 2) AS avg_score,
    ROUND(
        100.0 * SUM(CASE WHEN category = 'promoter' THEN 1 ELSE 0 END) / COUNT(*) -
        100.0 * SUM(CASE WHEN category = 'detractor' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS nps_score
FROM monthly_nps
GROUP BY month
ORDER BY month DESC;


-- =============================================================================
-- 6. FEATURE ADOPTION
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 6.1 Adoção de Features
-- -----------------------------------------------------------------------------

SELECT
    event_type AS feature,
    COUNT(*) AS total_usage,
    COUNT(DISTINCT user_id) AS unique_users,
    ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT user_id), 2) AS avg_usage_per_user
FROM events
WHERE event_type NOT IN ('page_view')
GROUP BY event_type
ORDER BY unique_users DESC;


-- -----------------------------------------------------------------------------
-- 6.2 Feature Adoption por Tipo de Usuário
-- -----------------------------------------------------------------------------

SELECT
    u.user_type,
    e.event_type AS feature,
    COUNT(DISTINCT e.user_id) AS users_using,
    COUNT(*) AS total_usage
FROM events e
JOIN users u ON e.user_id = u.user_id
WHERE e.event_type NOT IN ('page_view')
GROUP BY u.user_type, e.event_type
ORDER BY u.user_type, total_usage DESC;


-- =============================================================================
-- 7. DASHBOARD EXECUTIVO - RESUMO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 7.1 KPIs Resumo (Snapshot)
-- -----------------------------------------------------------------------------

WITH kpis AS (
    -- DAU atual
    SELECT 'DAU' AS metric,
           COUNT(DISTINCT user_id)::TEXT AS value
    FROM sessions
    WHERE DATE(session_start) = CURRENT_DATE - INTERVAL '1 day'

    UNION ALL

    -- MAU atual
    SELECT 'MAU',
           COUNT(DISTINCT user_id)::TEXT
    FROM sessions
    WHERE session_start >= CURRENT_DATE - INTERVAL '30 days'

    UNION ALL

    -- Total de usuários
    SELECT 'Total Users',
           COUNT(*)::TEXT
    FROM users

    UNION ALL

    -- Usuários ativos
    SELECT 'Active Users',
           COUNT(*)::TEXT
    FROM users WHERE is_active = TRUE

    UNION ALL

    -- Taxa de conversão
    SELECT 'Conversion Rate',
           ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2)::TEXT || '%'
    FROM users

    UNION ALL

    -- MRR
    SELECT 'MRR',
           'R$ ' || ROUND(SUM(price_monthly), 2)::TEXT
    FROM subscriptions WHERE status = 'active'
)
SELECT * FROM kpis;
