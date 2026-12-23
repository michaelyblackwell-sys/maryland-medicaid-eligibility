-- Analysis views. Run after 01_schema.sql and loading data/raw/*.csv.

-- 0. Settings from assumptions.csv, one row.
DROP VIEW IF EXISTS v_params;
CREATE VIEW v_params AS
SELECT
    MAX(CASE WHEN assumption = 'comparable_ratio_max'      THEN value END) AS ratio_max,
    CAST(MAX(CASE WHEN assumption = 'unwinding_baseline_period' THEN value END) AS INTEGER) AS baseline,
    CAST(MAX(CASE WHEN assumption = 'latest_period'             THEN value END) AS INTEGER) AS latest,
    CAST(MAX(CASE WHEN assumption = 'window_start'              THEN value END) AS INTEGER) AS window_start,
    CAST(MAX(CASE WHEN assumption = 'app_window_start'          THEN value END) AS INTEGER) AS app_window_start
FROM assumptions;

-- 1. One row per state and month with the measures the dashboard plots.
--    Processing shares use the processing-time buckets themselves as the denominator, because in
--    several states the buckets and the "determinations" count measure different things.
DROP VIEW IF EXISTS v_monthly;
CREATE VIEW v_monthly AS
SELECT
    m.state,
    p.state_name,
    m.reporting_period,
    DATE(SUBSTR(m.reporting_period, 1, 4) || '-' || SUBSTR(m.reporting_period, 5, 2) || '-01') AS month_start,
    CAST(SUBSTR(m.reporting_period, 5, 2) AS INTEGER) AS month_of_year,
    CASE WHEN CAST(SUBSTR(m.reporting_period, 5, 2) AS INTEGER) IN (11, 12, 1) THEN 'Nov-Jan' ELSE 'Feb-Oct' END AS season,
    m.new_applications,
    s.sbm_applications,
    s.total_state_applications,
    m.total_determinations,
    m.total_enrollment,
    m.medicaid_enrollment,
    m.chip_enrollment,
    m.child_enrollment,
    m.adult_medicaid_enrollment,
    ROUND(1000.0 * m.total_enrollment / p.pop_2025, 1) AS enrollment_per_1000,
    m.proc_under_24h + m.proc_24h_to_7d + m.proc_8_to_30d + m.proc_31_to_45d + m.proc_over_45d AS processed_total,
    ROUND(1.0 * (m.proc_under_24h + m.proc_24h_to_7d)
          / NULLIF(m.proc_under_24h + m.proc_24h_to_7d + m.proc_8_to_30d + m.proc_31_to_45d + m.proc_over_45d, 0), 3) AS share_within_7d,
    ROUND(1.0 * (m.proc_31_to_45d + m.proc_over_45d)
          / NULLIF(m.proc_under_24h + m.proc_24h_to_7d + m.proc_8_to_30d + m.proc_31_to_45d + m.proc_over_45d, 0), 3) AS share_over_30d,
    ROUND(1.0 * m.proc_over_45d
          / NULLIF(m.proc_under_24h + m.proc_24h_to_7d + m.proc_8_to_30d + m.proc_31_to_45d + m.proc_over_45d, 0), 3) AS share_over_45d,
    -- How many processing-time records there are per new application to the agency.
    -- Far above 1 means renewals are probably counted too, so the speed isn't comparable.
    ROUND(1.0 * (m.proc_under_24h + m.proc_24h_to_7d + m.proc_8_to_30d + m.proc_31_to_45d + m.proc_over_45d)
          / NULLIF(m.new_applications, 0), 2) AS processed_per_application,
    m.call_volume,
    m.call_wait_minutes,
    m.call_abandon_rate,
    (SELECT GROUP_CONCAT(f.measure || ': ' || f.footnote, ' | ') FROM pi_footnotes f
      WHERE f.state = m.state AND m.reporting_period BETWEEN f.period_from AND f.period_to) AS cms_footnotes
FROM pi_monthly m
JOIN population p USING (state)
LEFT JOIN pi_sbm s USING (state, reporting_period);

-- 2. Enrollment change since the month before unwinding renewals began (March 2023) to the latest month.
DROP VIEW IF EXISTS v_enrollment_change;
CREATE VIEW v_enrollment_change AS
WITH b AS (SELECT m.* FROM pi_monthly m, v_params p WHERE m.reporting_period = p.baseline),
     l AS (SELECT m.* FROM pi_monthly m, v_params p WHERE m.reporting_period = p.latest),
     a AS (SELECT state, adult_medicaid_enrollment AS adult_jul2024 FROM pi_monthly WHERE reporting_period = 202407)
SELECT
    pop.state,
    pop.state_name,
    b.total_enrollment                         AS enrollment_mar2023,
    l.total_enrollment                         AS enrollment_jul2026,
    l.total_enrollment - b.total_enrollment    AS enrollment_change,
    ROUND(1.0 * l.total_enrollment / b.total_enrollment - 1, 3)  AS enrollment_pct_change,
    ROUND(1000.0 * b.total_enrollment / pop.pop_2023, 1)         AS per_1000_mar2023,
    ROUND(1000.0 * l.total_enrollment / pop.pop_2025, 1)         AS per_1000_jul2026,
    b.child_enrollment                         AS child_mar2023,
    l.child_enrollment                         AS child_jul2026,
    ROUND(1.0 * l.child_enrollment / b.child_enrollment - 1, 3)  AS child_pct_change,
    ROUND(1.0 * (l.total_enrollment - l.child_enrollment) / (b.total_enrollment - b.child_enrollment) - 1, 3) AS non_child_pct_change,
    b.chip_enrollment                          AS chip_mar2023,
    l.chip_enrollment                          AS chip_jul2026,
    ROUND(1.0 * l.chip_enrollment / b.chip_enrollment - 1, 3)    AS chip_pct_change,
    ROUND(1.0 * l.medicaid_enrollment / b.medicaid_enrollment - 1, 3) AS medicaid_pct_change,
    a.adult_jul2024,
    l.adult_medicaid_enrollment                AS adult_jul2026,
    ROUND(1.0 * l.adult_medicaid_enrollment / a.adult_jul2024 - 1, 3) AS adult_pct_change_since_jul2024
FROM population pop
JOIN b USING (state) JOIN l USING (state) JOIN a USING (state);

-- 3. Processing speed for every state over the 12-month window, with a comparability flag.
DROP VIEW IF EXISTS v_processing_all_states;
CREATE VIEW v_processing_all_states AS
WITH t AS (
    SELECT state, new_applications,
           proc_under_24h + proc_24h_to_7d + proc_8_to_30d + proc_31_to_45d + proc_over_45d AS processed_total,
           proc_under_24h + proc_24h_to_7d AS within_7d,
           proc_31_to_45d + proc_over_45d  AS over_30d,
           proc_over_45d                   AS over_45d
    FROM pi_processing_12mo
)
SELECT
    t.state,
    t.new_applications,
    t.processed_total,
    ROUND(1.0 * t.processed_total / NULLIF(t.new_applications, 0), 2) AS processed_per_application,
    CASE WHEN t.new_applications = 0
           OR 1.0 * t.processed_total / t.new_applications > (SELECT ratio_max FROM v_params)
         THEN 'Not comparable'
         WHEN EXISTS (SELECT 1 FROM pi_footnotes f, v_params p
                      WHERE f.state = t.state AND f.measure = 'processing_time'
                        AND f.period_to >= p.window_start AND f.period_from <= p.latest)
         THEN 'Comparable, CMS caveat'
         ELSE 'Comparable' END AS comparability,
    ROUND(1.0 * t.within_7d / NULLIF(t.processed_total, 0), 3) AS share_within_7d,
    ROUND(1.0 * t.over_30d  / NULLIF(t.processed_total, 0), 3) AS share_over_30d,
    ROUND(1.0 * t.over_45d  / NULLIF(t.processed_total, 0), 3) AS share_over_45d,
    CASE WHEN t.state IN ('MD','DC','DE','NJ','PA','VA','WV') THEN 'Maryland and neighbors' ELSE 'Other states' END AS peer_group
FROM t;

-- 4. Ranks among comparable states only (1 = fastest / fewest late).
DROP VIEW IF EXISTS v_processing_rank;
CREATE VIEW v_processing_rank AS
SELECT
    state, share_within_7d, share_over_45d,
    RANK() OVER (ORDER BY share_within_7d DESC) AS rank_within_7d,
    RANK() OVER (ORDER BY share_over_45d ASC)   AS rank_fewest_over_45d,
    COUNT(*) OVER ()                            AS comparable_states
FROM v_processing_all_states
WHERE comparability LIKE 'Comparable%';

-- 5. Call center: the 12-month window, and peak season (Nov-Jan) vs. the rest of the year since Mar 2023.
DROP VIEW IF EXISTS v_call_center;
CREATE VIEW v_call_center AS
SELECT
    m.state,
    ROUND(AVG(CASE WHEN m.reporting_period >= p.window_start THEN m.call_abandon_rate END), 3) AS abandon_rate_12mo,
    ROUND(AVG(CASE WHEN m.reporting_period >= p.window_start THEN m.call_wait_minutes END), 1) AS wait_minutes_12mo,
    ROUND(SUM(CASE WHEN m.reporting_period >= p.window_start THEN m.call_volume END) / 12.0, 0) AS calls_per_month_12mo,
    ROUND(AVG(CASE WHEN v.season = 'Nov-Jan' THEN m.call_abandon_rate END), 3) AS abandon_rate_nov_jan,
    ROUND(AVG(CASE WHEN v.season = 'Feb-Oct' THEN m.call_abandon_rate END), 3) AS abandon_rate_feb_oct,
    MAX(m.call_abandon_rate) AS worst_month_abandon_rate,
    (SELECT reporting_period FROM pi_monthly x WHERE x.state = m.state
      ORDER BY x.call_abandon_rate DESC LIMIT 1) AS worst_month
FROM pi_monthly m
JOIN v_monthly v USING (state, reporting_period)
CROSS JOIN v_params p
WHERE m.call_abandon_rate IS NOT NULL
GROUP BY m.state;

-- 6. Applications per 1,000 residents per month, and the marketplace share, over the 6 months
--    after Maryland's January 2026 reporting change (before it, Maryland's marketplace count included renewals).
DROP VIEW IF EXISTS v_applications;
CREATE VIEW v_applications AS
SELECT
    v.state,
    ROUND(1.0 * SUM(v.total_state_applications) / COUNT(*), 0)                    AS applications_per_month,
    ROUND(1000.0 * SUM(v.total_state_applications) / COUNT(*) / pop.pop_2025, 2)   AS applications_per_1000_per_month,
    ROUND(1.0 * SUM(v.sbm_applications) / SUM(v.total_state_applications), 3) AS marketplace_share
FROM v_monthly v
JOIN population pop USING (state)
CROSS JOIN v_params p
WHERE v.reporting_period >= p.app_window_start
GROUP BY v.state;

-- 7. State scorecard: one row per state, the dashboard's main table.
DROP VIEW IF EXISTS v_scorecard;
CREATE VIEW v_scorecard AS
SELECT
    e.state, e.state_name,
    e.enrollment_jul2026, e.enrollment_pct_change, e.per_1000_jul2026,
    e.child_pct_change, e.chip_pct_change,
    pr.share_within_7d, pr.share_over_30d, pr.share_over_45d,
    pr.processed_per_application, pr.comparability,
    c.abandon_rate_12mo, c.wait_minutes_12mo, c.abandon_rate_nov_jan, c.abandon_rate_feb_oct,
    a.applications_per_1000_per_month, a.marketplace_share
FROM v_enrollment_change e
JOIN v_processing_all_states pr USING (state)
LEFT JOIN v_call_center c USING (state)
LEFT JOIN v_applications a USING (state);
