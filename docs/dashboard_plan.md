# Power BI dashboard plan

Seven pages. Each page answers one question and ends in something a state agency could act on.

## Before you start: load the data
1. Open Power BI Desktop and choose **Get data > Text/CSV**.
2. Load these five files from `data/clean/`, one at a time, choosing **Load** (not Transform) for each:
   `state_scorecard.csv`, `monthly_by_state.csv`, `enrollment_change.csv`, `processing_all_states.csv`, `call_center.csv`.
3. Open **Model view**. Drag `state` from `state_scorecard` onto `state` in each of the other four tables. Each should show as one to many (1 to *), with `state_scorecard` on the "one" side.
4. In **Table view**, select `monthly_by_state[month_start]` and set **Data type** to Date.
5. Set these columns to **Percentage** with 1 decimal (Column tools > Format): every column whose name contains `pct_change`, `share_`, `abandon_rate` or `marketplace_share`.
6. Create a measure table: **Home > Enter data**, name it `_Measures`, load it, then add the measures below to it with **New measure**.

```
Enrollment = SUM(monthly_by_state[total_enrollment])

Enrollment index (Mar 2023 = 100) =
VAR base = CALCULATE([Enrollment], monthly_by_state[reporting_period] = 202303,
                     REMOVEFILTERS(monthly_by_state[month_start]),
                     REMOVEFILTERS(monthly_by_state[reporting_period]))
RETURN DIVIDE([Enrollment], base) * 100

Child index (Mar 2023 = 100) =
VAR base = CALCULATE(SUM(monthly_by_state[child_enrollment]), monthly_by_state[reporting_period] = 202303,
                     REMOVEFILTERS(monthly_by_state[month_start]),
                     REMOVEFILTERS(monthly_by_state[reporting_period]))
RETURN DIVIDE(SUM(monthly_by_state[child_enrollment]), base) * 100

Share within 7 days =
DIVIDE(SUM(monthly_by_state[proc_under_24h]) + SUM(monthly_by_state[proc_24h_to_7d]),
       SUM(monthly_by_state[processed_total]))

Abandonment rate = AVERAGE(monthly_by_state[call_abandon_rate])

Maryland adult change = CALCULATE(MAX(enrollment_change[adult_pct_change_since_jul2024]), enrollment_change[state] = "MD")
```

## Page 1: Overview
Question: How is Maryland doing compared with its neighbors?
1. Add a **Text box** title: "Medicaid in Maryland and its neighbors, 2023 to 2026".
2. Add four **Card** visuals:
   - `state_scorecard[enrollment_pct_change]` filtered to MD (drag `state` to the card's filter pane, choose MD). Label: "Enrollment change since March 2023".
   - `state_scorecard[child_pct_change]` filtered to MD. Label: "Children".
   - `[Maryland adult change]`. Label: "Adults since July 2024".
   - `state_scorecard[abandon_rate_12mo]` filtered to MD. Label: "Calls abandoned, last 12 months".
3. Add a **Table** with `state_name`, `enrollment_pct_change`, `child_pct_change`, `share_within_7d`, `comparability`, `abandon_rate_12mo`. Sort by `enrollment_pct_change`, largest first.
4. Select the table, **Format > Cell elements**, turn on **Background color** for `enrollment_pct_change` (rules: green for the highest values, red for the lowest).
5. Add a **Slicer** on `state_scorecard[state]` so viewers can highlight one state.

## Page 2: Who kept coverage?
Question: Which groups did Maryland keep enrolled, and which did it lose?
1. Add a **Line chart**: X axis `monthly_by_state[month_start]`, Y axis `[Enrollment index (Mar 2023 = 100)]`, Legend `state`.
2. In **Format > Lines**, make the MD line thicker (3 px) and a dark color; set the other six to light gray.
3. Add a **Constant line** on the Y axis at 100 (Analytics pane > Constant line).
4. Add a **Clustered bar chart**: Y axis `enrollment_change[state]`, X axis `child_pct_change` and `non_child_pct_change`. Title: "Children held on better than adults".
5. Add a second **Clustered bar chart**: Y axis `state`, X axis `adult_pct_change_since_jul2024`. Sort ascending so Maryland, the largest drop, sits at the top. Title: "Adults since July 2024: Maryland lost the most".
6. Add a **Card** with `enrollment_change[chip_pct_change]` filtered to MD, labeled "CHIP growth in Maryland since March 2023".

## Page 3: How fast are applications decided?
Question: How quickly do states decide applications, and can Maryland's figures be compared?
1. Add a **100% stacked bar chart**: Y axis `processing_all_states[state]`, X axis the five columns from `monthly_by_state` (`proc_under_24h`, `proc_24h_to_7d`, `proc_8_to_30d`, `proc_31_to_45d`, `proc_over_45d`). Filter the visual to the seven neighbor states and to `reporting_period` 202508 to 202607.
2. Color the buckets from dark green (under 24 hours) to red (over 45 days).
3. Add a **Scatter chart** from `processing_all_states`: X axis `processed_per_application`, Y axis `share_within_7d`, Details `state`, Legend `comparability`. Add a **Constant line** on the X axis at 2. Title: "Right of the line, renewals are mixed in".
4. Add a **Line chart** for Maryland only: X axis `month_start`, Y axis `processed_per_application`. Add a constant line at 2. This shows the June 2026 drop to 1.7 and 1.1.
5. Add a **Card** with the text "Maryland, June to July 2026: 93% decided within 7 days" (Text box), and a small note under it: "Only two comparable months so far."
6. Add a **Table** from `processing_all_states` filtered to `comparability` starting with "Comparable", sorted by `rank_within_7d`, showing `state`, `share_within_7d`, `share_over_45d`, `rank_within_7d`.

## Page 4: Call centers
Question: Can people get through when they call?
1. Add a **Line chart**: X axis `month_start`, Y axis `[Abandonment rate]`, Legend `state`. Highlight MD as on page 2.
2. Add shaded bands for each November to January (Analytics pane > **Shade area**, or draw rectangles behind the chart) so the winter peaks stand out.
3. Add a **Clustered column chart** for MD only: X axis `season` (Nov-Jan vs. Feb-Oct) split by year using a filter on `reporting_period` (202411 to 202501, then 202511 to 202601). Simpler option: two **Card** visuals, "Winter 2024-25: 30% of calls abandoned, 15-minute waits" and "Winter 2025-26: 9%, under 4 minutes" (numbers from Q15 in `results/query_results.txt`).
4. Add a **Table** from `call_center`: `state`, `calls_per_month_12mo`, `wait_minutes_12mo`, `abandon_rate_12mo`, `worst_month`, `worst_month_abandon_rate`, sorted by `abandon_rate_12mo`, highest first.

## Page 5: Can we trust the numbers?
Question: Where does Maryland's reporting change, and what does that do to comparisons?
1. Add a **Line chart** for MD: X axis `month_start`, Y axis `total_determinations`, `sbm_applications` and `processed_total`.
2. Add three **annotations** (Text boxes with arrows) at January 2026 ("Marketplace applications drop from 160,434 to 13,010"), May 2026 ("Determinations drop from 99,794 to 19,571") and June 2026 ("Processing records drop from 166,565 to 20,597").
3. Add a **Table** with `monthly_by_state[state]`, `reporting_period` and `cms_footnotes`, filtered to rows where `cms_footnotes` is not blank, so viewers see the CMS notes behind each number.

## Page 6: Recommendations
Question: What should a state agency do next?
1. Add a **Text box** for each recommendation in the README, in the same order. Each box has three short lines: the finding with its number, the action, and the limit.
2. Next to each box, place the one visual that proves it (copy it from the page above with Ctrl+C, Ctrl+V, then shrink it):
   - Adult retention: the adult bar chart from page 2.
   - Reporting: the Maryland ratio line from page 3.
   - Winter call plan: the two winter cards from page 4.
   - Agency applications: a small **Line chart** of MD `new_applications` by `month_start`.
   - Neighbors' late decisions: the 100% stacked bar from page 3.
3. Add a **Button** on each box (Insert > Buttons > Blank, Action type **Page navigation**) that jumps to the full page behind it.

## Page 7: About
1. Paste the "Data sources", "Method" and "Limits" sections from the README into a text box.
2. Add the link to the GitHub repo: https://github.com/michaelyblackwell-sys/maryland-medicaid-eligibility

## Design
- One dark accent color for Maryland, light gray for the other states, red only for "late" or "worse".
- Percentages with one decimal, counts with thousands separators, no decimals.
- Put the data month ("Data through July 2026, CMS November 2026 release") in the footer of every page.
- Publish to the web from Power BI Service only once the checklist in `docs/sources.md` is done.
