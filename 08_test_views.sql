SELECT * FROM 
v_transactions_overview 
WHERE province = 'Homs';

refresh materialized view concurrently mv_directorate_metrics;

SELECT directorate_id,
       directorate_name,
       cached_tx_count,
       actual_tx_count,
       approved_count,
       rejected_count
FROM mv_directorate_metrics
ORDER BY directorate_id;