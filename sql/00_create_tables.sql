-- Run once in MySQL 8 before loading the CSVs (notebook 02 does this for you).
CREATE DATABASE IF NOT EXISTS credit_risk;
USE credit_risk;

DROP TABLE IF EXISTS monthly_snapshots, loans, borrowers, pincode_lookup, state_zone;

CREATE TABLE state_zone (
    state VARCHAR(40) PRIMARY KEY,
    zone  VARCHAR(20) NOT NULL
);

CREATE TABLE pincode_lookup (          -- built from the India Post API (notebook 01)
    pincode  INT PRIMARY KEY,
    district VARCHAR(60),
    state    VARCHAR(40) NOT NULL
);

CREATE TABLE borrowers (
    borrower_id         VARCHAR(10) PRIMARY KEY,
    age                 INT,
    employment_type     VARCHAR(20),
    monthly_income_band VARCHAR(10),
    credit_score_band   VARCHAR(10),
    pincode             INT
);

CREATE TABLE loans (
    loan_id           VARCHAR(10) PRIMARY KEY,
    borrower_id       VARCHAR(10),
    product           VARCHAR(20),
    sourcing_channel  VARCHAR(20),
    disbursal_month   DATE,
    disbursal_quarter VARCHAR(7),
    loan_amount       INT,
    tenure_months     INT,
    interest_rate_pct DECIMAL(4,1),
    emi               INT
);

CREATE TABLE monthly_snapshots (       -- fact table: one row per loan per month
    loan_id               VARCHAR(10),
    snapshot_month        DATE,
    month_seq             INT,          -- 1 = Apr 2023 ... 36 = Mar 2026 (easy "next month" joins)
    mob                   INT,          -- months on book
    overdue_opening       INT,
    emi_due               INT,
    demand                INT,          -- overdue_opening + emi_due
    collected             INT,
    prepaid_amount        INT,
    missed_emis           INT,
    dpd                   INT,
    dpd_bucket            VARCHAR(12),
    principal_outstanding INT,
    status                VARCHAR(12),
    PRIMARY KEY (loan_id, month_seq)
);
