# Sources

All data was downloaded on December 23, 2026. Every figure in `data/raw/` came straight from the official files below, not from web pages or reports.

## CMS Medicaid and CHIP Performance Indicator data
- Dataset: **State Medicaid and CHIP Applications, Eligibility Determinations, and Enrollment Data**, Centers for Medicare & Medicaid Services, November 2026 release (last modified November 30, 2026).
  - Dataset page: https://data.medicaid.gov/dataset/6165f45b-ca93-5bb5-9d06-db29c692a360
  - Full CSV download: https://download.medicaid.gov/data/pi-dataset-november-2026-release.csv
  - API used for the download (datastore query, resource `f8941b83-171a-552e-bac6-5fa2c5c2e2f4`):
    `https://data.medicaid.gov/api/1/datastore/query/6165f45b-ca93-5bb5-9d06-db29c692a360/0`
- Filters used:
  - States: MD, DC, DE, NJ, PA, VA, WV. Months: January 2023 to July 2026.
  - `final_report = Y` only. CMS publishes a preliminary and an updated report for most months. The final (updated) one is kept so no month is counted twice. August 2026 has only a preliminary report, so it is left out.
- Files built from it:
  - `data/raw/pi_monthly_neighbors.csv`: 301 rows (7 states x 43 months), 20 columns.
  - `data/raw/pi_sbm_applications.csv`: applications sent through each state's marketplace, and the state-level total.
  - `data/raw/pi_processing_all_states_12mo.csv`: all 50 states and DC, processing-time counts summed from August 2025 to July 2026 by the API's own `sum` query.
  - `data/raw/pi_footnotes.csv`: the CMS footnotes attached to these states' figures, shortened to date ranges.

## Population
- U.S. Census Bureau, Vintage 2025 state population estimates (July 1, 2023 and July 1, 2025), file NST-EST2025-ALLDATA.csv (columns POPESTIMATE2023 and POPESTIMATE2025), posted January 27, 2026:
  https://www2.census.gov/programs-surveys/popest/datasets/2020-2025/state/totals/NST-EST2025-ALLDATA.csv
- Same figures as republished by the Maryland Department of Planning, Table 1A (credits the Census Bureau Population Division, January 2026):
  https://planning.maryland.gov/MSDC/Documents/pop_estimate/estimates-post2010/table1A.pdf

## How the data was checked
1. **Totals check against CMS.** After copying the 301 monthly rows, a second API query asked CMS to add up 15 columns for each state. All 105 state totals matched the copied file exactly.
2. **Row checks** (run every time `scripts/build.py` runs):
   - Total enrollment = Medicaid + CHIP on every row.
   - Total determinations = Medicaid + CHIP determinations on every row.
   - State-level applications = agency applications + marketplace applications on every row.
   - The all-states file matches the monthly file for the seven states both cover.
3. **Population (checked December 23, 2026):** all 14 figures (7 states x 2 years) were read from the Census Bureau's own file and checked by eye against the Maryland Department of Planning table. Both sources agree with `data/raw/population.csv` for every figure, so nothing changed.

## Checklist before publishing
- [ ] Download the full CSV above, filter to the seven states and `final_report = Y`, and spot-check two months against `data/raw/pi_monthly_neighbors.csv` (suggest Maryland December 2025 and Virginia July 2026).
- [x] Confirm the seven state populations against the Census Bureau's own file (done December 23, 2026, all match).
- [ ] If CMS has released newer months, either note the release you used or rerun with the new file.
