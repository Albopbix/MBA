-- =============================================================================
-- JusAnalytics - Análise de Funil
-- =============================================================================
-- Autor: JusAnalytics Team
-- Data: Janeiro 2024
-- Descrição: Queries para análise de funil de conversão
-- =============================================================================

SET search_path TO jusanalytics;

-- =============================================================================
-- 1. FUNIL DE CONVERSÃO PRINCIPAL
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1.1 Funil Completo com Taxas de Conversão
-- -----------------------------------------------------------------------------

WITH funnel_steps AS (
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
),
funnel_with_prev AS (
    SELECT
        funnel_step,
        step_order,
        users,
        LAG(users) OVER (ORDER BY step_order) AS prev_step_users,
        FIRST_VALUE(users) OVER (ORDER BY step_order) AS first_step_users
    FROM funnel_steps
)
SELECT
    funnel_step AS step,
    users,
    ROUND(100.0 * users / first_step_users, 2) AS pct_of_total,
    ROUND(100.0 * users / NULLIF(prev_step_users, 0), 2) AS step_conversion_rate,
    prev_step_users - users AS dropoff,
    ROUND(100.0 * (prev_step_users - users) / NULLIF(prev_step_users, 0), 2) AS dropoff_rate
FROM funnel_with_prev
ORDER BY step_order;


-- -----------------------------------------------------------------------------
-- 1.2 Funil por Período (Mensal)
-- -----------------------------------------------------------------------------

WITH monthly_funnel AS (
    SELECT
        DATE_TRUNC('month', completed_at) AS month,
        funnel_step,
        COUNT(DISTINCT user_id) AS users
    FROM funnel_events
    GROUP BY DATE_TRUNC('month', completed_at), funnel_step
)
SELECT
    TO_CHAR(month, 'YYYY-MM') AS month,
    MAX(CASE WHEN funnel_step = 'visit' THEN users END) AS visit,
    MAX(CASE WHEN funnel_step = 'signup' THEN users END) AS signup,
    MAX(CASE WHEN funnel_step = 'activation' THEN users END) AS activation,
    MAX(CASE WHEN funnel_step = 'engagement' THEN users END) AS engagement,
    MAX(CASE WHEN funnel_step = 'conversion' THEN users END) AS conversion,
    MAX(CASE WHEN funnel_step = 'retention' THEN users END) AS retention,
    ROUND(100.0 * MAX(CASE WHEN funnel_step = 'conversion' THEN users END) /
        NULLIF(MAX(CASE WHEN funnel_step = 'visit' THEN users END), 0), 2) AS overall_conversion_pct
FROM monthly_funnel
GROUP BY month
ORDER BY month DESC;


-- =============================================================================
-- 2. FUNIL POR SEGMENTO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 2.1 Funil por Tipo de Usuário
-- -----------------------------------------------------------------------------

WITH segmented_funnel AS (
    SELECT
        u.user_type,
        f.funnel_step,
        COUNT(DISTINCT f.user_id) AS users
    FROM funnel_events f
    JOIN users u ON f.user_id = u.user_id
    GROUP BY u.user_type, f.funnel_step
),
visit_counts AS (
    SELECT user_type, users AS visit_users
    FROM segmented_funnel
    WHERE funnel_step = 'visit'
)
SELECT
    sf.user_type,
    sf.funnel_step,
    sf.users,
    ROUND(100.0 * sf.users / vc.visit_users, 2) AS conversion_from_visit
FROM segmented_funnel sf
JOIN visit_counts vc ON sf.user_type = vc.user_type
ORDER BY sf.user_type,
    CASE sf.funnel_step
        WHEN 'visit' THEN 1
        WHEN 'signup' THEN 2
        WHEN 'activation' THEN 3
        WHEN 'engagement' THEN 4
        WHEN 'conversion' THEN 5
        WHEN 'retention' THEN 6
    END;


-- -----------------------------------------------------------------------------
-- 2.2 Funil por Canal de Aquisição
-- -----------------------------------------------------------------------------

WITH channel_funnel AS (
    SELECT
        u.acquisition_source,
        f.funnel_step,
        COUNT(DISTINCT f.user_id) AS users
    FROM funnel_events f
    JOIN users u ON f.user_id = u.user_id
    GROUP BY u.acquisition_source, f.funnel_step
)
SELECT
    acquisition_source,
    MAX(CASE WHEN funnel_step = 'visit' THEN users END) AS visit,
    MAX(CASE WHEN funnel_step = 'signup' THEN users END) AS signup,
    MAX(CASE WHEN funnel_step = 'activation' THEN users END) AS activation,
    MAX(CASE WHEN funnel_step = 'conversion' THEN users END) AS conversion,
    ROUND(100.0 * MAX(CASE WHEN funnel_step = 'signup' THEN users END) /
        NULLIF(MAX(CASE WHEN funnel_step = 'visit' THEN users END), 0), 2) AS visit_to_signup_pct,
    ROUND(100.0 * MAX(CASE WHEN funnel_step = 'conversion' THEN users END) /
        NULLIF(MAX(CASE WHEN funnel_step = 'visit' THEN users END), 0), 2) AS visit_to_conversion_pct
FROM channel_funnel
GROUP BY acquisition_source
ORDER BY visit_to_conversion_pct DESC;


-- =============================================================================
-- 3. ANÁLISE DE DROP-OFF
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 3.1 Identificar Maior Ponto de Drop-off
-- -----------------------------------------------------------------------------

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
),
dropoff_calc AS (
    SELECT
        funnel_step,
        step_order,
        users,
        LAG(users) OVER (ORDER BY step_order) AS prev_users,
        LAG(funnel_step) OVER (ORDER BY step_order) AS prev_step
    FROM funnel_data
)
SELECT
    prev_step || ' -> ' || funnel_step AS transition,
    prev_users AS users_before,
    users AS users_after,
    prev_users - users AS users_lost,
    ROUND(100.0 * (prev_users - users) / prev_users, 2) AS dropoff_rate_pct
FROM dropoff_calc
WHERE prev_users IS NOT NULL
ORDER BY users_lost DESC;


-- =============================================================================
-- 4. TEMPO NO FUNIL
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 4.1 Tempo Médio entre Etapas
-- -----------------------------------------------------------------------------

WITH user_funnel_times AS (
    SELECT
        user_id,
        funnel_step,
        completed_at,
        LAG(completed_at) OVER (PARTITION BY user_id ORDER BY
            CASE funnel_step
                WHEN 'visit' THEN 1
                WHEN 'signup' THEN 2
                WHEN 'activation' THEN 3
                WHEN 'engagement' THEN 4
                WHEN 'conversion' THEN 5
                WHEN 'retention' THEN 6
            END
        ) AS prev_step_time,
        LAG(funnel_step) OVER (PARTITION BY user_id ORDER BY
            CASE funnel_step
                WHEN 'visit' THEN 1
                WHEN 'signup' THEN 2
                WHEN 'activation' THEN 3
                WHEN 'engagement' THEN 4
                WHEN 'conversion' THEN 5
                WHEN 'retention' THEN 6
            END
        ) AS prev_step
    FROM funnel_events
)
SELECT
    prev_step || ' -> ' || funnel_step AS transition,
    COUNT(*) AS users,
    ROUND(AVG(EXTRACT(EPOCH FROM (completed_at - prev_step_time)) / 3600), 2) AS avg_hours,
    ROUND(AVG(EXTRACT(EPOCH FROM (completed_at - prev_step_time)) / 86400), 2) AS avg_days,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY EXTRACT(EPOCH FROM (completed_at - prev_step_time)) / 86400), 2) AS median_days
FROM user_funnel_times
WHERE prev_step IS NOT NULL
GROUP BY prev_step, funnel_step
ORDER BY
    CASE prev_step
        WHEN 'visit' THEN 1
        WHEN 'signup' THEN 2
        WHEN 'activation' THEN 3
        WHEN 'engagement' THEN 4
        WHEN 'conversion' THEN 5
    END;


-- -----------------------------------------------------------------------------
-- 4.2 Time to Value
-- -----------------------------------------------------------------------------

WITH first_value_action AS (
    SELECT
        u.user_id,
        u.created_at,
        MIN(e.event_timestamp) AS first_value_time
    FROM users u
    LEFT JOIN events e ON u.user_id = e.user_id
        AND e.event_type IN ('search_query', 'process_view', 'document_download')
    GROUP BY u.user_id, u.created_at
)
SELECT
    DATE_TRUNC('month', created_at) AS cohort_month,
    COUNT(*) AS users,
    COUNT(first_value_time) AS users_with_value_action,
    ROUND(100.0 * COUNT(first_value_time) / COUNT(*), 2) AS pct_reached_value,
    ROUND(AVG(EXTRACT(EPOCH FROM (first_value_time - created_at)) / 60), 2) AS avg_minutes_to_value
FROM first_value_action
GROUP BY DATE_TRUNC('month', created_at)
ORDER BY cohort_month DESC;


-- =============================================================================
-- 5. RESUMO DO FUNIL
-- =============================================================================

WITH funnel_summary AS (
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
    FIRST_VALUE(users) OVER (ORDER BY step_order) AS top_of_funnel,
    ROUND(100.0 * users / FIRST_VALUE(users) OVER (ORDER BY step_order), 2) AS pct_of_top,
    LAG(users) OVER (ORDER BY step_order) - users AS lost_from_prev,
    ROUND(100.0 * users / NULLIF(LAG(users) OVER (ORDER BY step_order), 0), 2) AS step_rate
FROM funnel_summary
ORDER BY step_order;
