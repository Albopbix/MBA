-- =============================================================================
-- JusAnalytics - Análise de Testes A/B
-- =============================================================================
-- Autor: JusAnalytics Team
-- Data: Janeiro 2024
-- Descrição: Queries para análise estatística de testes A/B
-- =============================================================================

SET search_path TO jusanalytics;


-- =============================================================================
-- 1. VISÃO GERAL DOS TESTES
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1.1 Lista de Testes A/B com Status
-- -----------------------------------------------------------------------------

SELECT
    t.test_id,
    t.test_name,
    t.description,
    t.status,
    t.started_at,
    t.ended_at,
    COALESCE(t.ended_at, CURRENT_TIMESTAMP) - t.started_at AS duration,
    COUNT(DISTINCT a.user_id) AS total_participants,
    COUNT(DISTINCT CASE WHEN a.variant = 'control' THEN a.user_id END) AS control_users,
    COUNT(DISTINCT CASE WHEN a.variant = 'treatment' THEN a.user_id END) AS treatment_users
FROM ab_tests t
LEFT JOIN ab_test_assignments a ON t.test_id = a.test_id
GROUP BY t.test_id, t.test_name, t.description, t.status, t.started_at, t.ended_at
ORDER BY t.started_at DESC;


-- =============================================================================
-- 2. ANÁLISE DE MÉTRICAS POR VARIANTE
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 2.1 Métricas de Engajamento por Variante
-- -----------------------------------------------------------------------------

WITH test_users AS (
    SELECT
        a.test_id,
        t.test_name,
        a.user_id,
        a.variant,
        a.assigned_at
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
),
user_engagement AS (
    SELECT
        tu.test_id,
        tu.test_name,
        tu.variant,
        tu.user_id,
        COUNT(DISTINCT s.session_id) AS sessions,
        SUM(s.pages_viewed) AS total_pages,
        AVG(EXTRACT(EPOCH FROM (s.session_end - s.session_start))/60) AS avg_session_minutes,
        COUNT(DISTINCT DATE(s.session_start)) AS active_days
    FROM test_users tu
    LEFT JOIN sessions s ON tu.user_id = s.user_id
        AND s.session_start >= tu.assigned_at
    GROUP BY tu.test_id, tu.test_name, tu.variant, tu.user_id
)
SELECT
    test_name,
    variant,
    COUNT(*) AS users,
    ROUND(AVG(sessions), 2) AS avg_sessions,
    ROUND(AVG(total_pages), 2) AS avg_pages,
    ROUND(AVG(avg_session_minutes), 2) AS avg_session_duration,
    ROUND(AVG(active_days), 2) AS avg_active_days
FROM user_engagement
GROUP BY test_name, variant
ORDER BY test_name, variant;


-- -----------------------------------------------------------------------------
-- 2.2 Taxa de Conversão por Variante
-- -----------------------------------------------------------------------------

WITH test_conversions AS (
    SELECT
        t.test_name,
        a.variant,
        a.user_id,
        CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END AS converted
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
)
SELECT
    test_name,
    variant,
    COUNT(DISTINCT user_id) AS total_users,
    SUM(converted) AS conversions,
    ROUND(100.0 * SUM(converted) / COUNT(DISTINCT user_id), 4) AS conversion_rate_pct
FROM test_conversions
GROUP BY test_name, variant
ORDER BY test_name, variant;


-- -----------------------------------------------------------------------------
-- 2.3 Comparativo Detalhado Control vs Treatment
-- -----------------------------------------------------------------------------

WITH test_metrics AS (
    SELECT
        t.test_name,
        a.variant,
        a.user_id,
        -- Métricas de engajamento
        COUNT(DISTINCT s.session_id) AS sessions,
        COALESCE(SUM(s.pages_viewed), 0) AS pages,
        COALESCE(AVG(EXTRACT(EPOCH FROM (s.session_end - s.session_start))/60), 0) AS avg_duration,
        -- Métricas de conversão
        MAX(CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END) AS converted,
        -- Métricas de receita
        COALESCE(SUM(sub.price_monthly), 0) AS revenue
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN sessions s ON a.user_id = s.user_id AND s.session_start >= a.assigned_at
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    LEFT JOIN subscriptions sub ON a.user_id = sub.user_id AND sub.started_at >= a.assigned_at
    GROUP BY t.test_name, a.variant, a.user_id
),
variant_stats AS (
    SELECT
        test_name,
        variant,
        COUNT(*) AS n,
        -- Engajamento
        AVG(sessions) AS avg_sessions,
        STDDEV(sessions) AS std_sessions,
        AVG(pages) AS avg_pages,
        AVG(avg_duration) AS avg_duration,
        -- Conversão
        AVG(converted) AS conversion_rate,
        STDDEV(converted) AS std_conversion,
        -- Receita
        AVG(revenue) AS avg_revenue,
        STDDEV(revenue) AS std_revenue
    FROM test_metrics
    GROUP BY test_name, variant
)
SELECT
    test_name,
    variant,
    n AS sample_size,
    ROUND(avg_sessions, 2) AS avg_sessions,
    ROUND(avg_pages, 2) AS avg_pages,
    ROUND(avg_duration, 2) AS avg_duration_min,
    ROUND(100 * conversion_rate, 4) AS conversion_rate_pct,
    ROUND(avg_revenue, 2) AS avg_revenue
FROM variant_stats
ORDER BY test_name, variant;


-- =============================================================================
-- 3. ANÁLISE ESTATÍSTICA
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 3.1 Cálculo de Lift e Significância (Aproximação)
-- -----------------------------------------------------------------------------

WITH variant_conversions AS (
    SELECT
        t.test_name,
        a.variant,
        COUNT(DISTINCT a.user_id) AS n,
        SUM(CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END) AS conversions
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    GROUP BY t.test_name, a.variant
),
test_comparison AS (
    SELECT
        c.test_name,
        c.n AS control_n,
        c.conversions AS control_conversions,
        c.conversions::FLOAT / c.n AS control_rate,
        tr.n AS treatment_n,
        tr.conversions AS treatment_conversions,
        tr.conversions::FLOAT / tr.n AS treatment_rate
    FROM variant_conversions c
    JOIN variant_conversions tr ON c.test_name = tr.test_name
    WHERE c.variant = 'control' AND tr.variant = 'treatment'
)
SELECT
    test_name,
    control_n,
    ROUND(100 * control_rate, 4) AS control_rate_pct,
    treatment_n,
    ROUND(100 * treatment_rate, 4) AS treatment_rate_pct,
    ROUND(100 * (treatment_rate - control_rate), 4) AS absolute_lift_pct,
    ROUND(100 * (treatment_rate - control_rate) / NULLIF(control_rate, 0), 2) AS relative_lift_pct,
    -- Pooled standard error (aproximação)
    ROUND(
        SQRT(
            (control_rate * (1 - control_rate) / control_n) +
            (treatment_rate * (1 - treatment_rate) / treatment_n)
        ), 6
    ) AS pooled_se,
    -- Z-score aproximado
    ROUND(
        (treatment_rate - control_rate) /
        NULLIF(SQRT(
            (control_rate * (1 - control_rate) / control_n) +
            (treatment_rate * (1 - treatment_rate) / treatment_n)
        ), 0), 4
    ) AS z_score,
    -- Indicador de significância (|z| > 1.96 para 95% confiança)
    CASE
        WHEN ABS(
            (treatment_rate - control_rate) /
            NULLIF(SQRT(
                (control_rate * (1 - control_rate) / control_n) +
                (treatment_rate * (1 - treatment_rate) / treatment_n)
            ), 0)
        ) > 1.96 THEN 'Significativo (95%)'
        WHEN ABS(
            (treatment_rate - control_rate) /
            NULLIF(SQRT(
                (control_rate * (1 - control_rate) / control_n) +
                (treatment_rate * (1 - treatment_rate) / treatment_n)
            ), 0)
        ) > 1.645 THEN 'Significativo (90%)'
        ELSE 'Não significativo'
    END AS significance_status
FROM test_comparison;


-- -----------------------------------------------------------------------------
-- 3.2 Intervalo de Confiança para Taxa de Conversão
-- -----------------------------------------------------------------------------

WITH variant_stats AS (
    SELECT
        t.test_name,
        a.variant,
        COUNT(DISTINCT a.user_id) AS n,
        SUM(CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END)::FLOAT /
            COUNT(DISTINCT a.user_id) AS p
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    GROUP BY t.test_name, a.variant
)
SELECT
    test_name,
    variant,
    n AS sample_size,
    ROUND(100 * p, 4) AS conversion_rate_pct,
    -- 95% Confidence Interval (Wilson score interval approximation)
    ROUND(100 * (p - 1.96 * SQRT(p * (1 - p) / n)), 4) AS ci_lower_95,
    ROUND(100 * (p + 1.96 * SQRT(p * (1 - p) / n)), 4) AS ci_upper_95,
    -- Margin of error
    ROUND(100 * 1.96 * SQRT(p * (1 - p) / n), 4) AS margin_of_error
FROM variant_stats
WHERE n > 0
ORDER BY test_name, variant;


-- =============================================================================
-- 4. ANÁLISE TEMPORAL DOS TESTES
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 4.1 Evolução Diária das Métricas por Variante
-- -----------------------------------------------------------------------------

WITH daily_metrics AS (
    SELECT
        t.test_name,
        a.variant,
        DATE(s.session_start) AS date,
        COUNT(DISTINCT a.user_id) AS daily_active_users,
        COUNT(DISTINCT s.session_id) AS daily_sessions,
        AVG(s.pages_viewed) AS avg_pages
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    JOIN sessions s ON a.user_id = s.user_id
        AND s.session_start >= a.assigned_at
        AND s.session_start >= t.started_at
        AND (t.ended_at IS NULL OR s.session_start <= t.ended_at)
    GROUP BY t.test_name, a.variant, DATE(s.session_start)
)
SELECT
    test_name,
    variant,
    date,
    daily_active_users,
    daily_sessions,
    ROUND(avg_pages, 2) AS avg_pages,
    SUM(daily_sessions) OVER (PARTITION BY test_name, variant ORDER BY date) AS cumulative_sessions
FROM daily_metrics
ORDER BY test_name, date, variant;


-- -----------------------------------------------------------------------------
-- 4.2 Convergência da Taxa de Conversão ao Longo do Tempo
-- -----------------------------------------------------------------------------

WITH cumulative_conversions AS (
    SELECT
        t.test_name,
        a.variant,
        DATE(a.assigned_at) AS assignment_date,
        COUNT(DISTINCT a.user_id) AS daily_assignments,
        SUM(CASE WHEN f.funnel_step = 'conversion' THEN 1 ELSE 0 END) AS daily_conversions
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id AND f.funnel_step = 'conversion'
    GROUP BY t.test_name, a.variant, DATE(a.assigned_at)
),
running_totals AS (
    SELECT
        test_name,
        variant,
        assignment_date,
        SUM(daily_assignments) OVER (PARTITION BY test_name, variant ORDER BY assignment_date) AS cumulative_users,
        SUM(daily_conversions) OVER (PARTITION BY test_name, variant ORDER BY assignment_date) AS cumulative_conversions
    FROM cumulative_conversions
)
SELECT
    test_name,
    variant,
    assignment_date,
    cumulative_users,
    cumulative_conversions,
    ROUND(100.0 * cumulative_conversions / NULLIF(cumulative_users, 0), 4) AS running_conversion_rate
FROM running_totals
ORDER BY test_name, assignment_date, variant;


-- =============================================================================
-- 5. SEGMENTAÇÃO DE RESULTADOS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 5.1 Resultados por Tipo de Usuário
-- -----------------------------------------------------------------------------

WITH segmented_results AS (
    SELECT
        t.test_name,
        a.variant,
        u.user_type,
        COUNT(DISTINCT a.user_id) AS users,
        SUM(CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END) AS conversions
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    JOIN users u ON a.user_id = u.user_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    GROUP BY t.test_name, a.variant, u.user_type
)
SELECT
    test_name,
    user_type,
    MAX(CASE WHEN variant = 'control' THEN users END) AS control_users,
    MAX(CASE WHEN variant = 'control' THEN ROUND(100.0 * conversions / NULLIF(users, 0), 2) END) AS control_cvr,
    MAX(CASE WHEN variant = 'treatment' THEN users END) AS treatment_users,
    MAX(CASE WHEN variant = 'treatment' THEN ROUND(100.0 * conversions / NULLIF(users, 0), 2) END) AS treatment_cvr,
    ROUND(
        MAX(CASE WHEN variant = 'treatment' THEN 100.0 * conversions / NULLIF(users, 0) END) -
        MAX(CASE WHEN variant = 'control' THEN 100.0 * conversions / NULLIF(users, 0) END), 2
    ) AS lift_pct
FROM segmented_results
GROUP BY test_name, user_type
ORDER BY test_name, user_type;


-- -----------------------------------------------------------------------------
-- 5.2 Resultados por Canal de Aquisição
-- -----------------------------------------------------------------------------

WITH segmented_results AS (
    SELECT
        t.test_name,
        a.variant,
        u.acquisition_source,
        COUNT(DISTINCT a.user_id) AS users,
        SUM(CASE WHEN f.funnel_step = 'conversion' AND f.completed_at >= a.assigned_at THEN 1 ELSE 0 END) AS conversions
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    JOIN users u ON a.user_id = u.user_id
    LEFT JOIN funnel_events f ON a.user_id = f.user_id
    GROUP BY t.test_name, a.variant, u.acquisition_source
)
SELECT
    test_name,
    acquisition_source,
    MAX(CASE WHEN variant = 'control' THEN users END) AS control_users,
    MAX(CASE WHEN variant = 'control' THEN ROUND(100.0 * conversions / NULLIF(users, 0), 2) END) AS control_cvr,
    MAX(CASE WHEN variant = 'treatment' THEN users END) AS treatment_users,
    MAX(CASE WHEN variant = 'treatment' THEN ROUND(100.0 * conversions / NULLIF(users, 0), 2) END) AS treatment_cvr,
    ROUND(
        MAX(CASE WHEN variant = 'treatment' THEN 100.0 * conversions / NULLIF(users, 0) END) -
        MAX(CASE WHEN variant = 'control' THEN 100.0 * conversions / NULLIF(users, 0) END), 2
    ) AS lift_pct
FROM segmented_results
GROUP BY test_name, acquisition_source
HAVING MAX(CASE WHEN variant = 'control' THEN users END) >= 30
ORDER BY test_name, acquisition_source;


-- =============================================================================
-- 6. ANÁLISE DE GUARDRAIL METRICS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 6.1 Métricas de Guardrail (garantir que não houve impacto negativo)
-- -----------------------------------------------------------------------------

WITH guardrail_metrics AS (
    SELECT
        t.test_name,
        a.variant,
        -- Retenção D7
        COUNT(DISTINCT CASE
            WHEN s.session_start >= a.assigned_at + INTERVAL '7 days' THEN a.user_id
        END)::FLOAT / NULLIF(COUNT(DISTINCT a.user_id), 0) AS d7_retention,
        -- NPS médio
        AVG(n.score) AS avg_nps,
        -- Sessões por usuário
        AVG(session_count.sessions) AS avg_sessions
    FROM ab_test_assignments a
    JOIN ab_tests t ON a.test_id = t.test_id
    LEFT JOIN sessions s ON a.user_id = s.user_id AND s.session_start >= a.assigned_at
    LEFT JOIN nps_responses n ON a.user_id = n.user_id AND n.submitted_at >= a.assigned_at
    LEFT JOIN (
        SELECT user_id, COUNT(*) AS sessions
        FROM sessions
        GROUP BY user_id
    ) session_count ON a.user_id = session_count.user_id
    GROUP BY t.test_name, a.variant
)
SELECT
    test_name,
    variant,
    ROUND(100 * d7_retention, 2) AS d7_retention_pct,
    ROUND(avg_nps, 2) AS avg_nps_score,
    ROUND(avg_sessions, 2) AS avg_sessions_per_user
FROM guardrail_metrics
ORDER BY test_name, variant;


-- =============================================================================
-- 7. RELATÓRIO EXECUTIVO DE TESTE A/B
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 7.1 Resumo Executivo por Teste
-- -----------------------------------------------------------------------------

WITH test_summary AS (
    SELECT
        t.test_id,
        t.test_name,
        t.description,
        t.status,
        t.started_at,
        t.ended_at,
        a.variant,
        COUNT(DISTINCT a.user_id) AS users,
        SUM(CASE WHEN f.funnel_step = 'conversion' THEN 1 ELSE 0 END) AS conversions,
        COUNT(DISTINCT s.session_id) AS total_sessions,
        AVG(s.pages_viewed) AS avg_pages
    FROM ab_tests t
    JOIN ab_test_assignments a ON t.test_id = a.test_id
    LEFT JOIN sessions s ON a.user_id = s.user_id AND s.session_start >= a.assigned_at
    LEFT JOIN funnel_events f ON a.user_id = f.user_id AND f.completed_at >= a.assigned_at
    GROUP BY t.test_id, t.test_name, t.description, t.status, t.started_at, t.ended_at, a.variant
),
pivoted AS (
    SELECT
        test_name,
        description,
        status,
        started_at,
        ended_at,
        MAX(CASE WHEN variant = 'control' THEN users END) AS control_n,
        MAX(CASE WHEN variant = 'control' THEN conversions END) AS control_conv,
        MAX(CASE WHEN variant = 'treatment' THEN users END) AS treatment_n,
        MAX(CASE WHEN variant = 'treatment' THEN conversions END) AS treatment_conv
    FROM test_summary
    GROUP BY test_name, description, status, started_at, ended_at
)
SELECT
    test_name,
    description,
    status,
    started_at::DATE AS start_date,
    ended_at::DATE AS end_date,
    control_n + treatment_n AS total_participants,
    ROUND(100.0 * control_conv / NULLIF(control_n, 0), 2) AS control_cvr_pct,
    ROUND(100.0 * treatment_conv / NULLIF(treatment_n, 0), 2) AS treatment_cvr_pct,
    ROUND(
        100.0 * (treatment_conv::FLOAT / NULLIF(treatment_n, 0) - control_conv::FLOAT / NULLIF(control_n, 0)) /
        NULLIF(control_conv::FLOAT / NULLIF(control_n, 0), 0), 2
    ) AS relative_lift_pct,
    CASE
        WHEN treatment_conv::FLOAT / NULLIF(treatment_n, 0) > control_conv::FLOAT / NULLIF(control_n, 0)
        THEN 'Treatment Wins'
        WHEN treatment_conv::FLOAT / NULLIF(treatment_n, 0) < control_conv::FLOAT / NULLIF(control_n, 0)
        THEN 'Control Wins'
        ELSE 'No Difference'
    END AS winner
FROM pivoted
ORDER BY started_at DESC;


-- =============================================================================
-- 8. SAMPLE SIZE CALCULATOR (Referência)
-- =============================================================================

-- Fórmula para calcular tamanho de amostra necessário
-- n = 2 * (Z_alpha + Z_beta)^2 * p * (1-p) / (delta)^2
-- Onde:
--   Z_alpha = 1.96 (95% confiança)
--   Z_beta = 0.84 (80% poder)
--   p = baseline conversion rate
--   delta = minimum detectable effect

-- Exemplo: calcular tamanho de amostra para detectar 5% de lift
WITH sample_size_calc AS (
    SELECT
        0.10 AS baseline_rate,  -- 10% taxa de conversão base
        0.005 AS mde,           -- 0.5% de diferença absoluta (5% relativo)
        1.96 AS z_alpha,        -- 95% confiança
        0.84 AS z_beta          -- 80% poder
)
SELECT
    baseline_rate,
    ROUND(100 * mde / baseline_rate, 1) AS relative_mde_pct,
    ROUND(
        2 * POWER(z_alpha + z_beta, 2) * baseline_rate * (1 - baseline_rate) / POWER(mde, 2)
    ) AS required_sample_per_variant,
    ROUND(
        2 * 2 * POWER(z_alpha + z_beta, 2) * baseline_rate * (1 - baseline_rate) / POWER(mde, 2)
    ) AS total_required_sample
FROM sample_size_calc;
