-- All references are qualified so each view also works with the default database search path.
CREATE OR REPLACE VIEW basf_scm.v_annual AS
SELECT a.*, a.stock_m-a.raw_m-a.goods_m-a.advances_m AS rounding_m,
       b.url AS balance_url, p.url AS income_url, n.url AS inventory_url
FROM basf_scm.annual a
JOIN basf_scm.sources b ON b.source_key='bal'||a.report_year
JOIN basf_scm.sources p ON p.source_key='pl'||a.report_year
JOIN basf_scm.sources n ON n.source_key='inv'||a.report_year;

CREATE OR REPLACE VIEW basf_scm.v_palm AS
SELECT p.*, s.url AS source_url
FROM basf_scm.palm p JOIN basf_scm.sources s USING(source_key);

CREATE OR REPLACE VIEW basf_scm.v_states AS
SELECT DISTINCT state, 'Malaysia'::text AS country FROM basf_scm.mill;

CREATE OR REPLACE VIEW basf_scm.v_mills AS
SELECT m.period_end, m.state, m.source_key, s.url AS source_url,
       count(*)::int AS listed, sum(m.certified)::int AS certified,
       CASE WHEN extract(month FROM m.period_end)=6 THEN 'H1 ' ELSE 'H2 ' END
         || extract(year FROM m.period_end)::int AS half_label
FROM basf_scm.mill m JOIN basf_scm.sources s USING(source_key)
GROUP BY m.period_end,m.state,m.source_key,s.url;

-- Stable IDs let us distinguish changes in the list from changes in recorded status.
CREATE OR REPLACE VIEW basf_scm.v_mill_changes AS
WITH h1 AS (SELECT * FROM basf_scm.mill WHERE period_end=DATE '2025-06-30'),
     h2 AS (SELECT * FROM basf_scm.mill WHERE period_end=DATE '2025-12-31')
SELECT coalesce(h2.state,h1.state) AS state, coalesce(h2.mill_id,h1.mill_id) AS mill_id,
       CASE WHEN h1.mill_id IS NULL THEN 'Added to list'
            WHEN h2.mill_id IS NULL THEN 'Left list'
            WHEN h1.certified<h2.certified THEN 'Now certified'
            WHEN h1.certified>h2.certified THEN 'No longer certified'
            ELSE 'No status change' END AS movement
FROM h1 FULL JOIN h2 USING(mill_id);

-- Independent SQL check of the DAX calculations. Flows cover one fiscal year.
CREATE OR REPLACE VIEW basf_scm.v_metrics AS
WITH pairs AS (
  SELECT a.*, extract(year FROM a.period_end)::int AS fy,
         a.stock_m+a.ar_m-a.ap_m AS working_capital_m,
         b.stock_m AS prior_stock_m, (a.stock_m+b.stock_m)/2.0 AS avg_stock_m,
         (a.ar_m+b.ar_m)/2.0 AS avg_ar_m, (a.ap_m+b.ap_m)/2.0 AS avg_ap_m,
         (a.period_end - b.period_end) AS days_in_year
  FROM basf_scm.annual a LEFT JOIN basf_scm.annual b
       ON b.period_end = (a.period_end - interval '1 year')::date
), ratios AS (
  SELECT *, stock_m::numeric/nullif(prior_stock_m,0)-1 AS stock_yoy,
         cogs_m/nullif(avg_stock_m,0) AS turns,
         days_in_year*avg_stock_m/cogs_m AS dio, days_in_year*avg_ar_m/sales_m AS dso,
         days_in_year*avg_ap_m/cogs_m AS dpo
  FROM pairs
)
SELECT *, dio+dso-dpo AS ccc FROM ratios;
