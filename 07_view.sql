create or replace view v_transactions_overview as 
select t.id,
t.reference_number,
t.status,
t.created_at,
d.id as directorate_id,
d.name as directorate_name,
d.province,
e.id as created_by_id,
e.name as created_by_name
from transactions t
inner join directorates d on d.id = t.directorate_id
inner join employee e on e.id = t.created_by;




create materialized view if not exists mv_directorate_metrics as
select d.id as directorate_id,
d.name as directorate_name,
d.province,
d.transaction_count as cached_tx_count,
count(t.id) as actual_tx_count,
count(t.id) filter (where t.status = 'approved') as approved_count,
count(t.id) filter (where t.status = 'rejected') as rejected_count
from directorates d
left join transactions t on t.directorate_id = d.id
group by d.id, d.name, d.province, d.transaction_count;

create unique index if not exists uq_mv_directorate_metrics_id
on mv_directorate_metrics (directorate_id);

