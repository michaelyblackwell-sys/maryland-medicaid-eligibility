-- The questions the project answers. Each query runs on the views in 02_views.sql.

-- Q1. How far has enrollment fallen since unwinding began, and where does Maryland rank?
SELECT state, enrollment_mar2023, enrollment_jul2026, enrollment_change,
       enrollment_pct_change, per_1000_mar2023, per_1000_jul2026
FROM v_enrollment_change
ORDER BY enrollment_pct_change DESC;

-- Q2. Children: did child coverage hold up better than adult coverage, and how much moved to CHIP?
SELECT state, child_mar2023, child_jul2026, child_pct_change, non_child_pct_change,
       chip_mar2023, chip_jul2026, chip_pct_change, medicaid_pct_change
FROM v_enrollment_change
ORDER BY child_pct_change DESC;

-- Q3. Adults since July 2024 (the first month CMS reports adult enrollment).
SELECT state, adult_jul2024, adult_jul2026, adult_pct_change_since_jul2024
FROM v_enrollment_change
ORDER BY adult_pct_change_since_jul2024 DESC;

-- Q4. Application processing speed, Maryland and neighbors, Aug 2025 to Jul 2026.
SELECT state, new_applications, processed_total, processed_per_application, comparability,
       share_within_7d, share_over_30d, share_over_45d
FROM v_processing_all_states
WHERE peer_group = 'Maryland and neighbors'
ORDER BY share_within_7d DESC;

-- Q5. National benchmark: comparable states, fastest first, and where the neighbors land.
SELECT r.state, a.comparability, r.share_within_7d, r.rank_within_7d, r.share_over_45d, r.rank_fewest_over_45d, r.comparable_states
FROM v_processing_rank r JOIN v_processing_all_states a USING (state)
ORDER BY r.rank_within_7d;

-- Q6. Maryland month by month: when do processing-time counts line up with applications?
--     A ratio near 1 means the report covers applications only, and far above 1 means renewals are mixed in.
SELECT reporting_period, new_applications, total_determinations, processed_total,
       processed_per_application, share_within_7d, share_over_30d
FROM v_monthly
WHERE state = 'MD'
ORDER BY reporting_period;

-- Q7. Maryland in the months that are comparable (ratio at or under the limit).
SELECT state, COUNT(*) AS comparable_months,
       MIN(reporting_period) AS first_month, MAX(reporting_period) AS last_month,
       ROUND(1.0 * SUM(processed_total * share_within_7d) / SUM(processed_total), 3) AS share_within_7d,
       ROUND(1.0 * SUM(processed_total * share_over_30d) / SUM(processed_total), 3) AS share_over_30d
FROM v_monthly, v_params p
WHERE processed_per_application <= p.ratio_max AND state = 'MD'
GROUP BY state;

-- Q8. Late decisions: share of determinations past the 45-day federal limit, neighbors, by half-year.
SELECT state,
       CASE WHEN reporting_period % 100 <= 6 THEN (reporting_period / 100) || '-H1'
            ELSE (reporting_period / 100) || '-H2' END AS half_year,
       SUM(processed_total) AS processed,
       ROUND(1.0 * SUM(processed_total * share_over_45d) / SUM(processed_total), 3) AS share_over_45d
FROM v_monthly
WHERE state IN ('DC','NJ','VA','WV','PA')
GROUP BY state, half_year
ORDER BY state, half_year;

-- Q9. Call centers: hang-up (abandonment) rate and wait, last 12 months and by season.
SELECT state, calls_per_month_12mo, wait_minutes_12mo, abandon_rate_12mo,
       abandon_rate_nov_jan, abandon_rate_feb_oct, worst_month, worst_month_abandon_rate
FROM v_call_center
ORDER BY abandon_rate_12mo DESC;

-- Q10. Maryland's winter peaks: workload and hang-ups, Nov-Jan of each year vs. the year before.
SELECT reporting_period, total_determinations, total_state_applications, call_volume,
       call_wait_minutes, call_abandon_rate
FROM v_monthly
WHERE state = 'MD' AND month_of_year IN (11, 12, 1, 8)
ORDER BY reporting_period;

-- Q11. Applications per 1,000 residents and how many come through the state marketplace (Feb-Jul 2026).
SELECT state, applications_per_month, applications_per_1000_per_month, marketplace_share
FROM v_applications
ORDER BY applications_per_1000_per_month DESC;

-- Q12. Reporting breaks: months where a state's own counts jump by more than half from the month before.
WITH x AS (
    SELECT state, reporting_period, total_determinations, sbm_applications, processed_total,
           LAG(total_determinations) OVER (PARTITION BY state ORDER BY reporting_period) AS prev_det,
           LAG(sbm_applications)     OVER (PARTITION BY state ORDER BY reporting_period) AS prev_sbm,
           LAG(processed_total)      OVER (PARTITION BY state ORDER BY reporting_period) AS prev_proc
    FROM v_monthly
)
SELECT state, reporting_period,
       prev_det, total_determinations, prev_sbm, sbm_applications, prev_proc, processed_total
FROM x
WHERE state = 'MD'
  AND (ABS(total_determinations - prev_det) > 0.5 * prev_det
       OR ABS(sbm_applications - prev_sbm) > 0.5 * prev_sbm
       OR ABS(processed_total - prev_proc) > 0.5 * prev_proc)
ORDER BY reporting_period;

-- Q13. Maryland's applications to the Medicaid agency before and after July 2025 (monthly average).
SELECT CASE WHEN reporting_period < 202507 THEN 'Jan-Jun 2025' ELSE 'Jul 2025-Jun 2026' END AS period,
       ROUND(AVG(new_applications), 0) AS avg_monthly_agency_applications
FROM v_monthly
WHERE state = 'MD' AND reporting_period BETWEEN 202501 AND 202606
GROUP BY 1;

-- Q14. Footnotes CMS attaches to each state's figures.
SELECT state, measure, period_from, period_to, footnote FROM pi_footnotes ORDER BY state, measure, period_from;
;

-- Q15. Maryland call center, winter 2024-25 vs. winter 2025-26 (Nov, Dec, Jan).
SELECT CASE WHEN reporting_period BETWEEN 202411 AND 202501 THEN 'Winter 2024-25' ELSE 'Winter 2025-26' END AS winter,
       SUM(call_volume) AS calls,
       ROUND(AVG(call_wait_minutes), 1) AS avg_wait_minutes,
       ROUND(AVG(call_abandon_rate), 3) AS avg_abandon_rate,
       SUM(total_determinations) AS determinations
FROM v_monthly
WHERE state = 'MD' AND (reporting_period BETWEEN 202411 AND 202501 OR reporting_period BETWEEN 202511 AND 202601)
GROUP BY 1;

-- Q16. States whose processing-time data can't be compared (too many records per application).
SELECT state, new_applications, processed_total, processed_per_application
FROM v_processing_all_states
WHERE comparability = 'Not comparable'
ORDER BY processed_per_application DESC
