-- =============================================================================
-- JusAnalytics - Queries para Metabase Dashboard
-- =============================================================================
-- Este arquivo contém queries otimizadas para uso em dashboards do Metabase
-- =============================================================================


-- =============================================================================
-- CARD 1: KPIs Principais (Numbers)
-- =============================================================================

-- Total de Usuários
SELECT COUNT(*) AS total_users FROM users;

-- Usuários Ativos
SELECT COUNT(*) AS active_users FROM users WHERE is_active = TRUE;

-- Taxa de Conversão
SELECT
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate
FROM users;

-- MRR (Monthly Recurring Revenue)
SELECT ROUND(SUM(price_monthly), 2) AS mrr
FROM subscriptions
WHERE status = 'active';

-- NPS Score
WITH nps_calc AS (
    SELECT
        SUM(CASE WHEN score >= 9 THEN 1 ELSE 0 END) AS promoters,
        SUM(CASE WHEN score <= 6 THEN 1 ELSE 0 END) AS detractors,
        COUNT(*) AS total
    FROM nps_responses
)
SELECT ROUND(100.0 * promoters / total - 100.0 * detractors / total, 0) AS nps_score
FROM nps_calc;


-- =============================================================================
-- CARD 2: DAU/MAU Trend (Line Chart)
-- =============================================================================

-- DAU nos últimos 30 dias
SELECT
    DATE(session_start) AS date,
    COUNT(DISTINCT user_id) AS dau
FROM sessions
WHERE session_start >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(session_start)
ORDER BY date;

-- MAU por mês (últimos 12 meses)
SELECT
    DATE_TRUNC('month', session_start) AS month,
    COUNT(DISTINCT user_id) AS mau
FROM sessions
WHERE session_start >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY DATE_TRUNC('month', session_start)
ORDER BY month;


-- =============================================================================
-- CARD 3: Usuários por Plano (Pie Chart)
-- =============================================================================

SELECT
    plan_type,
    COUNT(*) AS users,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM users
GROUP BY plan_type
ORDER BY
    CASE plan_type
        WHEN 'free' THEN 1
        WHEN 'basic' THEN 2
        WHEN 'premium' THEN 3
        WHEN 'enterprise' THEN 4
    END;


-- =============================================================================
-- CARD 4: Usuários por Tipo (Bar Chart)
-- =============================================================================

SELECT
    user_type,
    COUNT(*) AS total_users,
    SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) AS paid_users,
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate
FROM users
GROUP BY user_type
ORDER BY total_users DESC;


-- =============================================================================
-- CARD 5: Funil de Conversão (Funnel Chart)
-- =============================================================================

WITH funnel_data AS (
    SELECT
        funnel_step,
        COUNT(DISTINCT user_id) AS users,
        CASE funnel_step
            WHEN 'visit' THEN 1
            WHEN 'signup' THEN 2
            WHEN 'activation' THEN 3
            WHEN 'engagement' THEN 4
            WHEN 'conversion' THEN 5
            WHEN 'retention' THEN 6
        END AS step_order
    FROM funnel_events
    GROUP BY funnel_step
)
SELECT
    funnel_step,
    users,
    ROUND(100.0 * users / FIRST_VALUE(users) OVER (ORDER BY step_order), 2) AS pct_of_total
FROM funnel_data
ORDER BY step_order;


-- =============================================================================
-- CARD 6: Crescimento de Usuários (Area Chart)
-- =============================================================================

SELECT
    DATE_TRUNC('month', created_at) AS month,
    COUNT(*) AS new_users,
    SUM(COUNT(*)) OVER (ORDER BY DATE_TRUNC('month', created_at)) AS cumulative_users
FROM users
GROUP BY DATE_TRUNC('month', created_at)
ORDER BY month;


-- =============================================================================
-- CARD 7: Top Estados (Map/Bar Chart)
-- =============================================================================

SELECT
    state,
    COUNT(*) AS users,
    SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) AS paid_users,
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate
FROM users
WHERE state IS NOT NULL
GROUP BY state
ORDER BY users DESC
LIMIT 10;


-- =============================================================================
-- CARD 8: Canais de Aquisição (Bar Chart)
-- =============================================================================

SELECT
    acquisition_source,
    COUNT(*) AS users,
    SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) AS converted,
    ROUND(100.0 * SUM(CASE WHEN plan_type != 'free' THEN 1 ELSE 0 END) / COUNT(*), 2) AS conversion_rate
FROM users
GROUP BY acquisition_source
ORDER BY users DESC;


-- =============================================================================
-- CARD 9: Distribuição de Sessões (Histogram)
-- =============================================================================

WITH user_sessions AS (
    SELECT
        user_id,
        COUNT(*) AS num_sessions
    FROM sessions
    GROUP BY user_id
)
SELECT
    CASE
        WHEN num_sessions = 1 THEN '1'
        WHEN num_sessions BETWEEN 2 AND 5 THEN '2-5'
        WHEN num_sessions BETWEEN 6 AND 10 THEN '6-10'
        WHEN num_sessions BETWEEN 11 AND 25 THEN '11-25'
        WHEN num_sessions BETWEEN 26 AND 50 THEN '26-50'
        ELSE '50+'
    END AS session_bucket,
    COUNT(*) AS users
FROM user_sessions
GROUP BY
    CASE
        WHEN num_sessions = 1 THEN '1'
        WHEN num_sessions BETWEEN 2 AND 5 THEN '2-5'
        WHEN num_sessions BETWEEN 6 AND 10 THEN '6-10'
        WHEN num_sessions BETWEEN 11 AND 25 THEN '11-25'
        WHEN num_sessions BETWEEN 26 AND 50 THEN '26-50'
        ELSE '50+'
    END
ORDER BY
    CASE
        WHEN session_bucket = '1' THEN 1
        WHEN session_bucket = '2-5' THEN 2
        WHEN session_bucket = '6-10' THEN 3
        WHEN session_bucket = '11-25' THEN 4
        WHEN session_bucket = '26-50' THEN 5
        ELSE 6
    END;


-- =============================================================================
-- CARD 10: Retenção por Cohort (Table/Heatmap)
-- =============================================================================

WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        user_id,
        DATE_TRUNC('month', session_start) AS activity_month
    FROM sessions
    GROUP BY user_id, DATE_TRUNC('month', session_start)
),
retention AS (
    SELECT
        TO_CHAR(uc.cohort_month, 'YYYY-MM') AS cohort,
        EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))::INT AS month_number,
        COUNT(DISTINCT uc.user_id) AS users
    FROM user_cohort uc
    JOIN user_activity ua ON uc.user_id = ua.user_id
    WHERE ua.activity_month >= uc.cohort_month
    GROUP BY uc.cohort_month, EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))
),
cohort_size AS (
    SELECT
        TO_CHAR(cohort_month, 'YYYY-MM') AS cohort,
        COUNT(*) AS size
    FROM user_cohort
    GROUP BY cohort_month
)
SELECT
    r.cohort,
    cs.size AS cohort_size,
    r.month_number,
    r.users,
    ROUND(100.0 * r.users / cs.size, 1) AS retention_pct
FROM retention r
JOIN cohort_size cs ON r.cohort = cs.cohort
WHERE r.month_number <= 6
ORDER BY r.cohort, r.month_number;


-- =============================================================================
-- CARD 11: NPS ao Longo do Tempo (Line Chart)
-- =============================================================================

WITH monthly_nps AS (
    SELECT
        DATE_TRUNC('month', submitted_at) AS month,
        SUM(CASE WHEN score >= 9 THEN 1 ELSE 0 END) AS promoters,
        SUM(CASE WHEN score <= 6 THEN 1 ELSE 0 END) AS detractors,
        COUNT(*) AS total
    FROM nps_responses
    GROUP BY DATE_TRUNC('month', submitted_at)
)
SELECT
    month,
    total AS responses,
    ROUND(100.0 * promoters / total - 100.0 * detractors / total, 0) AS nps_score
FROM monthly_nps
ORDER BY month;


-- =============================================================================
-- CARD 12: Eventos por Tipo (Bar Chart)
-- =============================================================================

SELECT
    event_type,
    COUNT(*) AS total_events,
    COUNT(DISTINCT user_id) AS unique_users,
    ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT user_id), 2) AS events_per_user
FROM events
WHERE event_type != 'page_view'
GROUP BY event_type
ORDER BY total_events DESC;


-- =============================================================================
-- CARD 13: MRR Trend (Line Chart)
-- =============================================================================

SELECT
    DATE_TRUNC('month', started_at) AS month,
    COUNT(DISTINCT user_id) AS subscribers,
    SUM(price_monthly) AS mrr,
    ROUND(AVG(price_monthly), 2) AS arpu
FROM subscriptions
WHERE status IN ('active', 'cancelled')
GROUP BY DATE_TRUNC('month', started_at)
ORDER BY month;


-- =============================================================================
-- CARD 14: Churn por Plano (Bar Chart)
-- =============================================================================

SELECT
    plan_type,
    COUNT(*) AS total_users,
    SUM(CASE WHEN is_active = FALSE THEN 1 ELSE 0 END) AS churned,
    ROUND(100.0 * SUM(CASE WHEN is_active = FALSE THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_rate
FROM users
WHERE plan_type != 'free'
GROUP BY plan_type
ORDER BY
    CASE plan_type
        WHEN 'basic' THEN 1
        WHEN 'premium' THEN 2
        WHEN 'enterprise' THEN 3
    END;


-- =============================================================================
-- CARD 15: Sessões por Dispositivo (Donut Chart)
-- =============================================================================

SELECT
    device_type,
    COUNT(*) AS sessions,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM sessions
GROUP BY device_type
ORDER BY sessions DESC;


-- =============================================================================
-- CARD 16: Atividade por Hora (Heatmap)
-- =============================================================================

SELECT
    EXTRACT(DOW FROM session_start) AS day_of_week,
    EXTRACT(HOUR FROM session_start) AS hour,
    COUNT(*) AS sessions
FROM sessions
GROUP BY EXTRACT(DOW FROM session_start), EXTRACT(HOUR FROM session_start)
ORDER BY day_of_week, hour;


-- =============================================================================
-- CARD 17: Resultados de Testes A/B (Table)
-- =============================================================================

WITH test_results AS (
    SELECT
        t.test_name,
        a.variant,
        COUNT(DISTINCT a.user_id) AS users,
        SUM(CASE WHEN f.funnel_step = 'conversion' THEN 1 ELSE 0 END) AS conversions
    FROM ab_tests t
    JOIN ab_test_assignments a ON t.test_id = a.test_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    GROUP BY t.test_name, a.variant
)
SELECT
    test_name,
    MAX(CASE WHEN variant = 'control' THEN users END) AS control_users,
    MAX(CASE WHEN variant = 'control' THEN conversions END) AS control_conv,
    ROUND(100.0 * MAX(CASE WHEN variant = 'control' THEN conversions END) /
        NULLIF(MAX(CASE WHEN variant = 'control' THEN users END), 0), 2) AS control_rate,
    MAX(CASE WHEN variant = 'treatment' THEN users END) AS treatment_users,
    MAX(CASE WHEN variant = 'treatment' THEN conversions END) AS treatment_conv,
    ROUND(100.0 * MAX(CASE WHEN variant = 'treatment' THEN conversions END) /
        NULLIF(MAX(CASE WHEN variant = 'treatment' THEN users END), 0), 2) AS treatment_rate
FROM test_results
GROUP BY test_name;


-- =============================================================================
-- CARD 18: LTV por Plano (Bar Chart)
-- =============================================================================

WITH subscription_metrics AS (
    SELECT
        plan_type,
        AVG(price_monthly) AS avg_price,
        AVG(
            CASE
                WHEN ended_at IS NOT NULL
                THEN EXTRACT(EPOCH FROM (ended_at - started_at)) / 86400 / 30
                ELSE EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - started_at)) / 86400 / 30
            END
        ) AS avg_lifetime_months
    FROM subscriptions
    GROUP BY plan_type
)
SELECT
    plan_type,
    ROUND(avg_price, 2) AS avg_monthly_price,
    ROUND(avg_lifetime_months, 1) AS avg_months,
    ROUND(avg_price * avg_lifetime_months, 2) AS estimated_ltv
FROM subscription_metrics
ORDER BY estimated_ltv DESC;
