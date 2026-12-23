"""Build the Medicaid eligibility database and export clean tables.

Usage:  python3 scripts/build.py          (run from the project folder)

Loads data/raw/*.csv into medicaid_eligibility.db (SQLite), creates the views in sql/,
checks the data, runs the questions in sql/03_questions.sql, and writes the dashboard
tables to data/clean/.
"""
import csv
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW, CLEAN, SQL = ROOT / "data" / "raw", ROOT / "data" / "clean", ROOT / "sql"
DB = ROOT / "medicaid_eligibility.db"

TABLES = {  # table name -> raw csv
    "pi_monthly": "pi_monthly_neighbors.csv",
    "pi_sbm": "pi_sbm_applications.csv",
    "pi_processing_12mo": "pi_processing_all_states_12mo.csv",
    "pi_footnotes": "pi_footnotes.csv",
    "population": "population.csv",
    "assumptions": "assumptions.csv",
}


def load(con):
    for table, fname in TABLES.items():
        with open(RAW / fname, newline="") as f:
            rows = list(csv.DictReader(f))
        cols = list(rows[0].keys())
        con.executemany(
            f"INSERT INTO {table} ({','.join(cols)}) VALUES ({','.join('?' * len(cols))})",
            [[r[c] if r[c] != "" else None for c in cols] for r in rows],
        )


def check(con):
    """Stop the build if the source tables don't add up."""
    one = lambda q: con.execute(q).fetchone()[0]
    assert one("SELECT COUNT(*) FROM pi_monthly") == 301, "expected 7 states x 43 months"
    assert one("SELECT COUNT(DISTINCT state) FROM pi_processing_12mo") == 51, "expected 50 states + DC"
    assert one("SELECT COUNT(*) FROM pi_monthly WHERE total_enrollment <> medicaid_enrollment + chip_enrollment") == 0
    assert one("SELECT COUNT(*) FROM pi_monthly WHERE total_determinations <> "
               "eligible_medicaid_at_application + eligible_chip_at_application") == 0
    assert one("SELECT COUNT(*) FROM pi_sbm s JOIN pi_monthly m USING (state, reporting_period) "
               "WHERE s.total_state_applications <> m.new_applications + s.sbm_applications") == 0
    # The all-states file must agree with the monthly file for the seven states it shares.
    diff = one("""
        SELECT COUNT(*) FROM pi_processing_12mo a JOIN (
            SELECT state, SUM(new_applications) n, SUM(proc_under_24h) p1, SUM(proc_over_45d) p5
            FROM pi_monthly, v_params p WHERE reporting_period >= p.window_start GROUP BY state) b USING (state)
        WHERE a.new_applications <> b.n OR a.proc_under_24h <> b.p1 OR a.proc_over_45d <> b.p5""")
    assert diff == 0, "all-states file disagrees with the monthly file"


def export(con, query, fname):
    cur = con.execute(query)
    with open(CLEAN / fname, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow([d[0] for d in cur.description])
        w.writerows(cur.fetchall())


def main():
    DB.unlink(missing_ok=True)
    CLEAN.mkdir(parents=True, exist_ok=True)
    con = sqlite3.connect(DB)
    con.executescript((SQL / "01_schema.sql").read_text())
    load(con)
    con.executescript((SQL / "02_views.sql").read_text())
    con.commit()
    check(con)

    export(con, "SELECT * FROM v_scorecard ORDER BY state", "state_scorecard.csv")
    export(con, "SELECT * FROM v_monthly ORDER BY state, reporting_period", "monthly_by_state.csv")
    export(con, "SELECT * FROM v_enrollment_change ORDER BY state", "enrollment_change.csv")
    export(con, "SELECT a.*, r.rank_within_7d, r.rank_fewest_over_45d FROM v_processing_all_states a "
                "LEFT JOIN v_processing_rank r USING (state) ORDER BY a.state", "processing_all_states.csv")
    export(con, "SELECT * FROM v_call_center ORDER BY state", "call_center.csv")

    for i, stmt in enumerate(s for s in (SQL / "03_questions.sql").read_text().split(";") if "SELECT" in s):
        cur = con.execute(stmt)
        print(f"\n--- Q{i + 1} ---")
        print(" | ".join(d[0] for d in cur.description))
        for row in cur.fetchall():
            print(" | ".join(str(v) for v in row))
    con.close()


if __name__ == "__main__":
    main()
