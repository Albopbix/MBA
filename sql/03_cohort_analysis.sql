-- =============================================================================
-- JusAnalytics - Análise de Cohort
-- =============================================================================
-- Autor: JusAnalytics Team
-- Data: Janeiro 2024
-- Descrição: Queries para análise de cohort e retenção
-- =============================================================================

SET search_path TO jusanalytics;

-- =============================================================================
-- 1. COHORT DE RETENÇÃO CLÁSSICO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1.1 Cohort de Retenção Mensal (Matriz Completa)
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        s.user_id,
        DATE_TRUNC('month', s.session_start) AS activity_month
    FROM sessions s
    GROUP BY s.user_id, DATE_TRUNC('month', s.session_start)
),
cohort_data AS (
    SELECT
        uc.cohort_month,
        ua.activity_month,
        COUNT(DISTINCT uc.user_id) AS users
    FROM user_cohort uc
    LEFT JOIN user_activity ua ON uc.user_id = ua.user_id
    WHERE ua.activity_month >= uc.cohort_month
    GROUP BY uc.cohort_month, ua.activity_month
),
cohort_size AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT user_id) AS cohort_users
    FROM user_cohort
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(cd.cohort_month, 'YYYY-MM') AS cohort,
    cs.cohort_users AS cohort_size,
    EXTRACT(MONTH FROM AGE(cd.activity_month, cd.cohort_month))::INT AS month_number,
    cd.users AS active_users,
    ROUND(100.0 * cd.users / cs.cohort_users, 2) AS retention_pct
FROM cohort_data cd
JOIN cohort_size cs ON cd.cohort_month = cs.cohort_month
ORDER BY cd.cohort_month, month_number;


-- -----------------------------------------------------------------------------
-- 1.2 Cohort Pivot Table (Formato Matriz)
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        s.user_id,
        DATE_TRUNC('month', s.session_start) AS activity_month
    FROM sessions s
    GROUP BY s.user_id, DATE_TRUNC('month', s.session_start)
),
cohort_retention AS (
    SELECT
        uc.cohort_month,
        EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))::INT AS month_number,
        COUNT(DISTINCT uc.user_id) AS users
    FROM user_cohort uc
    LEFT JOIN user_activity ua ON uc.user_id = ua.user_id
    WHERE ua.activity_month >= uc.cohort_month
    GROUP BY uc.cohort_month, EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT user_id) AS size
    FROM user_cohort
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(cr.cohort_month, 'YYYY-MM') AS cohort,
    cs.size AS cohort_size,
    MAX(CASE WHEN month_number = 0 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M0",
    MAX(CASE WHEN month_number = 1 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M1",
    MAX(CASE WHEN month_number = 2 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M2",
    MAX(CASE WHEN month_number = 3 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M3",
    MAX(CASE WHEN month_number = 4 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M4",
    MAX(CASE WHEN month_number = 5 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M5",
    MAX(CASE WHEN month_number = 6 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M6"
FROM cohort_retention cr
JOIN cohort_size cs ON cr.cohort_month = cs.cohort_month
GROUP BY cr.cohort_month, cs.size
ORDER BY cr.cohort_month;


-- =============================================================================
-- 2. COHORT POR SEGMENTO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 2.1 Cohort por Tipo de Usuário
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        user_type,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        s.user_id,
        DATE_TRUNC('month', s.session_start) AS activity_month
    FROM sessions s
    GROUP BY s.user_id, DATE_TRUNC('month', s.session_start)
),
cohort_retention AS (
    SELECT
        uc.user_type,
        uc.cohort_month,
        EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))::INT AS month_number,
        COUNT(DISTINCT uc.user_id) AS users
    FROM user_cohort uc
    LEFT JOIN user_activity ua ON uc.user_id = ua.user_id
    WHERE ua.activity_month >= uc.cohort_month
    GROUP BY uc.user_type, uc.cohort_month, EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))
),
cohort_size AS (
    SELECT user_type, cohort_month, COUNT(DISTINCT user_id) AS size
    FROM user_cohort
    GROUP BY user_type, cohort_month
)
SELECT
    cr.user_type,
    TO_CHAR(cr.cohort_month, 'YYYY-MM') AS cohort,
    cs.size AS cohort_size,
    MAX(CASE WHEN month_number = 0 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M0",
    MAX(CASE WHEN month_number = 1 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M1",
    MAX(CASE WHEN month_number = 2 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M2",
    MAX(CASE WHEN month_number = 3 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M3"
FROM cohort_retention cr
JOIN cohort_size cs ON cr.cohort_month = cs.cohort_month AND cr.user_type = cs.user_type
GROUP BY cr.user_type, cr.cohort_month, cs.size
ORDER BY cr.user_type, cr.cohort_month;


-- -----------------------------------------------------------------------------
-- 2.2 Cohort por Canal de Aquisição
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        acquisition_source,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
user_activity AS (
    SELECT
        s.user_id,
        DATE_TRUNC('month', s.session_start) AS activity_month
    FROM sessions s
    GROUP BY s.user_id, DATE_TRUNC('month', s.session_start)
),
cohort_retention AS (
    SELECT
        uc.acquisition_source,
        uc.cohort_month,
        EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))::INT AS month_number,
        COUNT(DISTINCT uc.user_id) AS users
    FROM user_cohort uc
    LEFT JOIN user_activity ua ON uc.user_id = ua.user_id
    WHERE ua.activity_month >= uc.cohort_month
    GROUP BY uc.acquisition_source, uc.cohort_month, EXTRACT(MONTH FROM AGE(ua.activity_month, uc.cohort_month))
),
cohort_size AS (
    SELECT acquisition_source, cohort_month, COUNT(DISTINCT user_id) AS size
    FROM user_cohort
    GROUP BY acquisition_source, cohort_month
)
SELECT
    cr.acquisition_source,
    TO_CHAR(cr.cohort_month, 'YYYY-MM') AS cohort,
    cs.size AS cohort_size,
    MAX(CASE WHEN month_number = 0 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M0",
    MAX(CASE WHEN month_number = 1 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M1",
    MAX(CASE WHEN month_number = 2 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M2",
    MAX(CASE WHEN month_number = 3 THEN ROUND(100.0 * users / cs.size, 1) END) AS "M3"
FROM cohort_retention cr
JOIN cohort_size cs ON cr.cohort_month = cs.cohort_month AND cr.acquisition_source = cs.acquisition_source
GROUP BY cr.acquisition_source, cr.cohort_month, cs.size
ORDER BY cr.acquisition_source, cr.cohort_month;


-- =============================================================================
-- 3. COHORT DE REVENUE
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 3.1 Revenue Cohort (LTV ao longo do tempo)
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', created_at) AS cohort_month
    FROM users
),
monthly_revenue AS (
    SELECT
        s.user_id,
        DATE_TRUNC('month', s.started_at) AS revenue_month,
        s.price_monthly AS revenue
    FROM subscriptions s
    WHERE s.status IN ('active', 'cancelled')
),
cohort_revenue AS (
    SELECT
        uc.cohort_month,
        EXTRACT(MONTH FROM AGE(mr.revenue_month, uc.cohort_month))::INT AS month_number,
        SUM(mr.revenue) AS total_revenue,
        COUNT(DISTINCT uc.user_id) AS paying_users
    FROM user_cohort uc
    JOIN monthly_revenue mr ON uc.user_id = mr.user_id
    WHERE mr.revenue_month >= uc.cohort_month
    GROUP BY uc.cohort_month, EXTRACT(MONTH FROM AGE(mr.revenue_month, uc.cohort_month))
),
cohort_size AS (
    SELECT cohort_month, COUNT(DISTINCT user_id) AS size
    FROM user_cohort
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(cr.cohort_month, 'YYYY-MM') AS cohort,
    cs.size AS cohort_size,
    cr.month_number,
    cr.paying_users,
    ROUND(cr.total_revenue, 2) AS revenue,
    ROUND(cr.total_revenue / cs.size, 2) AS revenue_per_user,
    SUM(cr.total_revenue) OVER (
        PARTITION BY cr.cohort_month
        ORDER BY cr.month_number
    ) AS cumulative_revenue
FROM cohort_revenue cr
JOIN cohort_size cs ON cr.cohort_month = cs.cohort_month
ORDER BY cr.cohort_month, cr.month_number;


-- =============================================================================
-- 4. ANÁLISE DE CHURN POR COHORT
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 4.1 Churn Rate por Cohort
-- -----------------------------------------------------------------------------

WITH user_cohort AS (
    SELECT
        user_id,
        DATE_TRUNC('month', created_at) AS cohort_month,
        is_active
    FROM users
),
cohort_churn AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size,
        SUM(CASE WHEN is_active = FALSE THEN 1 ELSE 0 END) AS churned_users,
        SUM(CASE WHEN is_active = TRUE THEN 1 ELSE 0 END) AS active_users
    FROM user_cohort
    GROUP BY cohort_month
)
SELECT
    TO_CHAR(cohort_month, 'YYYY-MM') AS cohort,
    cohort_size,
    churned_users,
    active_users,
    ROUND(100.0 * churned_users / cohort_size, 2) AS churn_rate_pct,
    ROUND(100.0 * active_users / cohort_size, 2) AS retention_rate_pct
FROM cohort_churn
ORDER BY cohort_month;


-- -----------------------------------------------------------------------------
-- 4.2 Comparação de Cohorts
-- -----------------------------------------------------------------------------

WITH cohort_metrics AS (
    SELECT
        DATE_TRUNC('month', u.created_at) AS cohort_month,
        COUNT(DISTINCT u.user_id) AS cohort_size,
        COUNT(DISTINCT CASE
            WHEN s.session_start >= u.created_at + INTERVAL '30 days'
            AND s.session_start < u.created_at + INTERVAL '60 days'
            THEN u.user_id
        END)::FLOAT / COUNT(DISTINCT u.user_id) AS retention_m1,
        SUM(CASE WHEN u.plan_type != 'free' THEN 1 ELSE 0 END)::FLOAT / COUNT(*) AS conversion_rate,
        COUNT(s.session_id)::FLOAT / COUNT(DISTINCT u.user_id) AS avg_sessions
    FROM users u
    LEFT JOIN sessions s ON u.user_id = s.user_id
    GROUP BY DATE_TRUNC('month', u.created_at)
    HAVING COUNT(DISTINCT u.user_id) >= 100
)
SELECT
    TO_CHAR(cohort_month, 'YYYY-MM') AS cohort,
    cohort_size,
    ROUND(100 * retention_m1, 2) AS retention_m1_pct,
    ROUND(100 * conversion_rate, 2) AS conversion_pct,
    ROUND(avg_sessions, 2) AS avg_sessions,
    RANK() OVER (ORDER BY retention_m1 DESC) AS retention_rank,
    RANK() OVER (ORDER BY conversion_rate DESC) AS conversion_rank
FROM cohort_metrics
ORDER BY cohort_month;
