# Medicaid applications and enrollment: Maryland vs. its neighbors

When pandemic coverage rules ended, every state had to decide again who still qualified for Medicaid. I wanted to see how Maryland, my own state, handled it next to Delaware, DC, New Jersey, Pennsylvania, Virginia and West Virginia. On the whole it did better than its neighbors, though I wouldn't say the same for adults.

I looked at who stayed enrolled, how fast applications are decided, whether callers get through, and whether the numbers each state reports can be trusted for comparisons. For each finding I say what I think a state agency should do about it.

**Tools:** SQL (SQLite), Python for loading, and an interactive web page.

**Live page:** https://michaelyblackwell-sys.github.io/medicaid.html

**Code and data:** https://github.com/michaelyblackwell-sys/maryland-medicaid-eligibility

**Data:** CMS Medicaid and CHIP Performance Indicator data, January 2023 to July 2026 (November 2026 release), and Census Bureau population estimates.

## The questions

1. How much enrollment did each state lose after "unwinding" renewals began in April 2023, and which groups kept coverage?
2. How quickly does each state decide applications, and how many decisions miss the 45-day federal limit?
3. Can people reach the call center, especially in the winter peak?
4. Are the states' reported numbers consistent enough to compare?

## Key findings

- **Maryland kept the most people covered.** Enrollment fell 18.4% from March 2023 to July 2026 (1,708,368 to 1,394,108), the smallest drop of the seven. The neighbors fell 19.1% (DC) to 26.7% (West Virginia).
- **Children held on, and many moved to CHIP.** Maryland's child enrollment fell only 9.1%, against 25.4% for everyone else. CHIP grew 20.3% (166,686 to 200,585) while Medicaid fell 22.6%.
- **Adults are Maryland's weak spot.** Since July 2024, the first month CMS reports adults, Maryland's adult enrollment fell 16.8% (872,036 to 725,846). That is the steepest drop of the seven. The others fell 4.8% (New Jersey) to 12.5% (Virginia).
- **Maryland's processing-speed figures can't be compared yet.** Over the last 12 months Maryland reported 13 processing-time records for every application, because renewals were counted with applications (CMS footnote: "Includes Renewals and/or Redeterminations"). In June and July 2026, the only months that line up with applications, Maryland decided 93% within 7 days. Over the full year, only Massachusetts (98.9%) beat that among the 44 states whose data is comparable.
- **Maryland's reporting changed three times in six months.** Marketplace applications dropped from 160,434 to 13,010 in January 2026, determinations from 99,794 to 19,571 in May 2026, and processing records from 166,565 to 20,597 in June 2026. The CMS footnote stayed the same throughout.
- **Applications sent straight to the Maryland agency rose 65%** in July 2025, from 6,567 a month (January to June 2025) to 10,859 a month (July 2025 to June 2026), and stayed there.
- **Maryland fixed its winter call-center problem.** In November 2024 to January 2025, 30% of callers hung up before getting through, after 15-minute waits on average. A year later it was 9% with under 4-minute waits, while calls fell 14% and determinations fell only 4%.
- **Neighbors have backlogs Maryland doesn't.** Over the last 12 months 18.3% of Virginia's decisions and 24.3% of DC's took more than 45 days. Virginia has been between 18% and 23% in every half-year since 2023. Pennsylvania's callers hung up 26.1% of the time, with 15.7-minute waits.

## Recommendations

These follow the findings above, each with what the data can't tell me. Query numbers refer to `sql/03_questions.sql` and `results/query_results.txt`.

1. **Focus renewal work on adults.** Adult enrollment fell 16.8% since July 2024, the most of the seven (Q3), while children fell only 9.1% since March 2023 (Q2). I would renew more adults automatically using wage and benefit data the state already holds, send reminders before their renewal dates, and track how many lose coverage over paperwork each month. *What I can't tell:* CMS doesn't say why adults left, and some may have found job coverage. Its renewal outcomes data would show how many were removed for paperwork.
2. **Report application decisions separately from renewals.** Maryland shows 13 processing records per application over 12 months, and only 2 months that can be compared (Q4, Q6, Q7). Splitting them every month, publishing a note on the June 2026 change and asking CMS to update its footnote would let Maryland show its 93% within 7 days next to other states. *What I can't tell:* two months is too short to call it a trend.
3. **Keep a public change log for every metric sent to CMS.** Maryland's reporting broke three times in six months while the footnote stayed the same (Q12). The log only needs to say what changed, from which month, and why. *What I can't tell:* I found the breaks from sudden jumps, so a smaller change could have slipped past me.
4. **Check the higher volume before staffing for it.** Applications sent to the agency are up 65% from July 2025 (Q13). Either more people are applying directly or the count changed, for example because applications moved from the marketplace count to the agency's. *What I can't tell:* which of the two it is.
5. **Write down what fixed the winter call center, and repeat it.** Abandoned calls fell from 30% to 9% and waits from 15 minutes to under 4 (Q15). Whatever changed (staffing, callbacks, scheduling) is worth doing every November to January, with an alert if abandonment passes 10% in any month. *What I can't tell:* how much of the gain is just lower demand, since calls fell 14%. Maryland's counts also include marketplace and other program calls.
6. **In Virginia and DC, clear the oldest cases first.** 18.3% of Virginia's decisions and 24.3% of DC's took more than 45 days (Q4, Q8). I would sort the backlog by age and report the over-45-day share monthly against a target. *What I can't tell:* how alike the counts are, since each state measures processing slightly differently. Virginia's figures have no CMS footnote.
7. **Check that states are comparable before ranking them.** 7 of 51 report more processing records than the data can explain (Q16), so anyone benchmarking with CMS data should run a check like the one here first. *What I can't tell:* exactly where the line belongs. My cut-off of 2 records per application is a judgment call, and you can change it in `data/raw/assumptions.csv`.

## Data sources

| Data | Source | Why this one |
|---|---|---|
| Monthly applications, determinations, processing times, enrollment and call-center figures by state | CMS, State Medicaid and CHIP Applications, Eligibility Determinations, and Enrollment Data (Performance Indicator data), November 2026 release | The official monthly report every state sends to CMS |
| Processing times for all 50 states and DC, August 2025 to July 2026 | Same dataset, summed by the CMS API | National benchmark for the neighbors |
| State population, July 1, 2023 and 2025 | Census Bureau Vintage 2025 state estimates (NST-EST2025-ALLDATA), checked against the Maryland Department of Planning Table 1A | Per-resident rates |

Full links, the download date and how every figure was checked are in [docs/sources.md](docs/sources.md).

## Method

1. **Months:** January 2023 to July 2026, using each month's final (updated) CMS report. March 2023 is the baseline, the last month before unwinding renewals began.
2. **Enrollment change** compares July 2026 with March 2023. Adult enrollment starts in July 2024, so adults are measured from then.
3. **Processing speed** is the share of decisions in each time bucket (under 24 hours, 1 to 7 days, 8 to 30, 31 to 45, over 45 days), using the buckets themselves as the total.
4. **Comparability check:** a state's processing data is marked "Not comparable" when it reports more than 2 processing records per new application. That pattern means renewals are mixed in. States with a CMS footnote on processing time are marked "Comparable, CMS caveat".
5. **Call center** figures are monthly averages of each state's reported wait and abandonment rate. Winter means November, December and January.
6. **Reporting breaks** are months where a Maryland count changes by more than half from the month before.

## Repository layout

```
data/raw/        source tables as downloaded, one CSV per source
data/clean/      cleaned tables with the results
sql/01_schema.sql      tables
sql/02_views.sql       analysis views (monthly measures, enrollment change, processing, call center, scorecard)
sql/03_questions.sql   the questions above, one query each
scripts/build.py       loads the CSVs into SQLite, checks them, runs the SQL, exports data/clean/
results/query_results.txt   output of every query
docs/sources.md             source links and verification log
```

To rebuild: `python3 scripts/build.py > results/query_results.txt` (Python 3 standard library only, nothing to install). The script recreates `medicaid_eligibility.db`, which is left out of the repo because it is rebuilt from the CSVs. The build stops if any data check fails.

## Main table: `data/clean/state_scorecard.csv`

| Column | Meaning |
|---|---|
| state, state_name | Two-letter code and name |
| enrollment_jul2026, enrollment_pct_change | Medicaid and CHIP enrollment in July 2026, and change since March 2023 |
| per_1000_jul2026 | Enrollees per 1,000 residents (2025 population) |
| child_pct_change, chip_pct_change | Change in child and CHIP enrollment since March 2023 |
| share_within_7d, share_over_30d, share_over_45d | Share of decisions by processing time, August 2025 to July 2026 |
| processed_per_application, comparability | Processing records per new application, and the comparability flag |
| abandon_rate_12mo, wait_minutes_12mo | Call-center abandonment and average wait, last 12 months |
| abandon_rate_nov_jan, abandon_rate_feb_oct | Abandonment in winter months vs. the rest of the year, since March 2023 |
| applications_per_1000_per_month, marketplace_share | Applications per 1,000 residents and the share sent through the state marketplace, February to July 2026 |

`monthly_by_state.csv` has every state and month with the same measures, plus the CMS footnotes for that month.

## Limits

- States report to CMS in slightly different ways. CMS footnotes flag some differences, but not all. Footnotes are recorded here only for the seven focus states.
- Processing-time counts cover MAGI determinations (income-based Medicaid and CHIP). Disability-based applications are not included.
- Maryland's processing figures are comparable for only two months (June and July 2026).
- Enrollment counts are point-in-time totals. They show how many people are covered, not how many joined or left.
- DC reports zero determinations at application, and Maryland and Pennsylvania count renewals in theirs, so "eligible at application" counts are not compared across states.
- Call-center figures are state-reported averages and include calls about other programs in some states (Maryland's include marketplace calls).
- August 2026 has only a preliminary report and is left out. CMS revises figures, so newer releases may differ slightly.
