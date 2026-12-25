CREATE OR REPLACE FUNCTION audit_hierarchy_cycles(p_employee_id INT DEFAULT NULL)
RETURNS TABLE (
    level_up      INT,
    path_arr      INT[],
    is_cycle      BOOLEAN,
    employee_name TEXT,
    manager_name  TEXT
)
LANGUAGE sql
STABLE
AS $$
    WITH RECURSIVE managers_chain_cycle AS (
        SELECT h.employee_id,
               h.manager_id,
               0 AS level_up,
               ARRAY[h.employee_id] AS path_arr,
               FALSE AS is_cycle
        FROM org_hierarchy h
        WHERE h.to_date IS NULL
          AND (p_employee_id IS NULL OR h.employee_id = p_employee_id)

        UNION ALL

        SELECT h.employee_id,
               h.manager_id,
               mc.level_up + 1,
               mc.path_arr || h.employee_id,
               (h.employee_id = ANY(mc.path_arr)) AS is_cycle
        FROM org_hierarchy h
        INNER JOIN managers_chain_cycle mc ON h.employee_id = mc.manager_id
        WHERE h.to_date IS NULL
          AND NOT mc.is_cycle
    )
    SELECT mc.level_up,
           mc.path_arr,
           mc.is_cycle,
           e.name::TEXT AS employee_name,
           m.name::TEXT AS manager_name
    FROM managers_chain_cycle mc
    INNER JOIN employee e ON e.id = mc.employee_id
    LEFT JOIN employee m  ON m.id = mc.manager_id
    WHERE mc.is_cycle
    ORDER BY mc.level_up;
$$;