-- Run psql from the repository root. Every operation is part of one transaction.
\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(603302514);
CREATE SCHEMA IF NOT EXISTS basf_scm;
SET LOCAL search_path TO basf_scm, pg_catalog;

CREATE TABLE IF NOT EXISTS sources (
    source_key text PRIMARY KEY, url text NOT NULL CHECK (url LIKE 'https://%')
);
CREATE TABLE IF NOT EXISTS annual (
    period_end date PRIMARY KEY CHECK (extract(month FROM period_end)=12 AND extract(day FROM period_end)=31),
    sales_m integer NOT NULL CHECK (sales_m>0),
    cogs_m integer NOT NULL CHECK (cogs_m>0),
    stock_m integer NOT NULL CHECK (stock_m>0),
    raw_m integer NOT NULL CHECK (raw_m>=0),
    goods_m integer NOT NULL CHECK (goods_m>=0),
    advances_m integer NOT NULL CHECK (advances_m>=0),
    ar_m integer NOT NULL CHECK (ar_m>=0),
    ap_m integer NOT NULL CHECK (ap_m>=0),
    report_year smallint NOT NULL CHECK (report_year-extract(year FROM period_end) BETWEEN 0 AND 1),
    CHECK (abs(stock_m-raw_m-goods_m-advances_m)<=1)
);
CREATE TABLE IF NOT EXISTS palm (
    period_end date PRIMARY KEY REFERENCES annual(period_end),
    oil_cert_pct numeric(5,2) NOT NULL CHECK (oil_cert_pct BETWEEN 0 AND 100),
    trace_pct numeric(5,2) NOT NULL CHECK (trace_pct BETWEEN 0 AND 100),
    source_key text NOT NULL REFERENCES sources(source_key)
);
CREATE TABLE IF NOT EXISTS mill (
    period_end date NOT NULL, mill_id text NOT NULL CHECK (mill_id ~ '^PO[0-9]+$'),
    state text NOT NULL CHECK (state <> '' AND state = trim(state)),
    certified smallint NOT NULL CHECK (certified IN (0,1)),
    source_key text NOT NULL REFERENCES sources(source_key),
    PRIMARY KEY (period_end, mill_id)
);

-- Replace only the case-study snapshot. A failed file, constraint or test rolls everything back.
DELETE FROM mill;
DELETE FROM palm;
DELETE FROM annual;
DELETE FROM sources;
\copy sources FROM 'data/sources.csv' CSV HEADER
\copy annual FROM 'data/annual.csv' CSV HEADER
\copy palm FROM 'data/palm.csv' CSV HEADER
\copy mill FROM 'data/mills_my.csv' CSV HEADER
\ir views.sql
\ir ../tests/reconcile.sql
COMMIT;
