-- Medicaid and CHIP applications, eligibility and enrollment: Maryland vs. its neighbors
-- Schema. Written for SQLite; uses standard SQL so it ports to SQL Server or Postgres with small changes.

DROP TABLE IF EXISTS pi_monthly;
CREATE TABLE pi_monthly (                   -- CMS Performance Indicator data, final (updated) reports only
    state                             TEXT NOT NULL,
    reporting_period                  INTEGER NOT NULL,   -- YYYYMM
    expanded_medicaid                 TEXT,
    new_applications                  INTEGER,            -- submitted to the Medicaid/CHIP agency
    eligible_medicaid_at_application  INTEGER,
    eligible_chip_at_application      INTEGER,
    total_determinations              INTEGER,            -- people found eligible at application
    child_enrollment                  INTEGER,
    total_enrollment                  INTEGER,            -- Medicaid + CHIP
    medicaid_enrollment               INTEGER,
    chip_enrollment                   INTEGER,
    adult_medicaid_enrollment         INTEGER,            -- reported from July 2024 on
    proc_under_24h                    INTEGER,            -- MAGI determinations by processing time
    proc_24h_to_7d                    INTEGER,
    proc_8_to_30d                     INTEGER,
    proc_31_to_45d                    INTEGER,
    proc_over_45d                     INTEGER,
    call_volume                       INTEGER,
    call_wait_minutes                 REAL,
    call_abandon_rate                 REAL,               -- share of calls hung up before an answer
    PRIMARY KEY (state, reporting_period)
);

DROP TABLE IF EXISTS pi_sbm;
CREATE TABLE pi_sbm (                       -- applications coming in through a state-based marketplace
    state                     TEXT NOT NULL,
    reporting_period          INTEGER NOT NULL,
    sbm_applications          INTEGER,
    total_state_applications  INTEGER,                    -- agency + marketplace
    PRIMARY KEY (state, reporting_period)
);

DROP TABLE IF EXISTS pi_processing_12mo;
CREATE TABLE pi_processing_12mo (           -- every state, Aug 2025 to Jul 2026 summed (CMS API aggregate)
    state             TEXT PRIMARY KEY,
    months            INTEGER,
    new_applications  INTEGER,
    proc_under_24h    INTEGER,
    proc_24h_to_7d    INTEGER,
    proc_8_to_30d     INTEGER,
    proc_31_to_45d    INTEGER,
    proc_over_45d     INTEGER
);

DROP TABLE IF EXISTS pi_footnotes;
CREATE TABLE pi_footnotes (
    state        TEXT NOT NULL,
    measure      TEXT NOT NULL,
    period_from  INTEGER NOT NULL,
    period_to    INTEGER NOT NULL,
    footnote     TEXT NOT NULL
);

DROP TABLE IF EXISTS population;
CREATE TABLE population (                   -- Census Vintage 2025 estimates, July 1
    state       TEXT PRIMARY KEY,
    state_name  TEXT NOT NULL,
    pop_2023    INTEGER NOT NULL,
    pop_2025    INTEGER NOT NULL
);

DROP TABLE IF EXISTS assumptions;
CREATE TABLE assumptions (
    assumption  TEXT PRIMARY KEY,
    value       REAL NOT NULL,
    note        TEXT
);
