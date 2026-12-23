DO $checks$
BEGIN
    IF (SELECT count(*) FROM basf_scm.sources)<>20
       OR (SELECT count(*) FROM basf_scm.v_annual)<>10
       OR (SELECT count(*) FROM basf_scm.v_palm)<>6
       OR (SELECT count(*) FROM basf_scm.mill)<>914
       OR (SELECT count(*) FROM basf_scm.v_mills)<>24
       OR (SELECT count(*) FROM basf_scm.v_states)<>12 THEN
        RAISE EXCEPTION 'Unexpected grain, missing year or source in the pinned BASF snapshot';
    END IF;
    IF (SELECT count(ccc) FROM basf_scm.v_metrics)<>9 OR
       NOT EXISTS (SELECT FROM basf_scm.v_metrics WHERE fy=2025 AND stock_m=12168
          AND working_capital_m=15009 AND round(stock_yoy*100,2)=-11.06
          AND round(dio,1)=104.1 AND round(turns,2)=3.50)
       OR NOT EXISTS (SELECT FROM basf_scm.v_metrics WHERE fy=2024 AND days_in_year=366)
       OR NOT EXISTS (SELECT FROM basf_scm.v_metrics WHERE fy=2016 AND dio IS NULL)
       OR (SELECT sum(abs(rounding_m)) FROM basf_scm.v_annual)<>1 THEN
        RAISE EXCEPTION 'Financial reconciliation failed';
    END IF;
    IF NOT EXISTS (SELECT FROM basf_scm.v_palm WHERE period_end='2025-12-31' AND
                    oil_cert_pct=79.2 AND trace_pct=98) OR
       (SELECT sum(listed) FROM basf_scm.v_mills WHERE half_label='H2 2025')<>458 OR
       (SELECT sum(certified) FROM basf_scm.v_mills WHERE half_label='H2 2025')<>138 OR
       (SELECT sum(certified) FROM basf_scm.v_mills WHERE half_label='H1 2025')<>135 OR
       (SELECT count(*) FROM basf_scm.v_mill_changes WHERE movement='Now certified')<>3 OR
       (SELECT count(*) FROM basf_scm.v_mill_changes WHERE movement='Added to list')<>4 OR
       (SELECT count(*) FROM basf_scm.v_mill_changes WHERE movement='Left list')<>2 THEN
        RAISE EXCEPTION 'Palm sourcing or Malaysia snapshot check failed';
    END IF;
END
$checks$;
