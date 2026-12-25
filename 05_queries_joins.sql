select t.id , t.status, d.name as directorate_name
from transactions t inner join directorates d on d.id= t.directorate_id;


select d.id, d.name as directorate_name,t.reference_number, t.status
from directorates d left join transactions t on t.directorate_id= d.id;


select ts.transaction_id, ts.action_type, e.id as employee_id,
 e.name as employee_name from transaction_steps ts
  right join employee e on e.id= ts.employee_id; 

select coalesce(t.id, s.transaction_id) as tx_id,
 t.status,s.action_type from  transactions t 
 full join transaction_steps s on s.transaction_id= t.id;

 select d.name as directorate_name,
    r.name as role_name from directorates d
    cross join roles r 
    order by d.name, r.name;

    with recursive managers_chain as(
 select h.employee_id,
     h.manager_id,
     0 as level_up
     from org_hierarchy h
     where h.employee_id = 2 and h.to_date is null

     union all
     select h.employee_id,
       h.manager_id,
       mc.level_up +1
       from org_hierarchy h
       inner join managers_chain mc on h.employee_id = mc.manager_id
       where h.to_date is null
)
cycle employee_id set is_cycle using path_arr
select mc.level_up,
e.name as employee_name,
m.name as manager_name
from managers_chain mc
inner join employee e on e.id = mc.employee_id
left join employee m on m.id = mc.manager_id
where not mc.is_cycle
order by mc.level_up;

