BEGIN;
INSERT INTO roles (role, name, is_active)
SELECT v.role, v.name, v.is_active
FROM (
    VALUES
        ('employee',        'employee...',        TRUE),
        ('head_of_dept',    'head_of_dept...',    TRUE),
        ('director',        'director...',        TRUE),
        ('general_manager', 'general_manager...', TRUE)
) AS v(role, name, is_active)
WHERE NOT EXISTS (
    SELECT 1
    FROM roles r
    WHERE r.role = v.role OR r.name = v.name
);
WITH ins_emp AS (
    INSERT INTO employee (name, email, is_active, hire_date, end_date, role)
    VALUES
        ('ahmd', 'ahmd@gov.sy', TRUE, '2018-01-10', NULL, 'general_manager'),
        ('omar',   'omar@gov.sy',  TRUE, '2019-03-15', NULL, 'director'),
        ('zaid', 'zaid@gov.sy',  TRUE, '2020-06-01', NULL, 'head_of_dept'),
        ('amal',    'amal@gov.sy',     TRUE, '2022-02-20', NULL, 'employee'),
        ('jana',   'jana@gov.sy',    TRUE, '2024-09-01', NULL, 'employee')
    ON CONFLICT (email) DO NOTHING
    RETURNING id, email
),
emp AS (
    SELECT id, email FROM ins_emp
    UNION
    SELECT id, email FROM employee
    WHERE email IN (
        'ahmd@gov.sy',
        'omar@gov.sy',
        'zaid@gov.sy',
        'amal@gov.sy',
        'jana@gov.sy'
    )
),

ins_dir AS (
    INSERT INTO directorates (name, province, is_active, transaction_count)
    VALUES
        ('dir1', 'Homs', TRUE, 0),
        ('dir2','Homs', TRUE, 0)
    ON CONFLICT (name) DO NOTHING
    RETURNING id, name
),
dirs AS (
    SELECT id, name FROM ins_dir
    UNION
    SELECT id, name FROM directorates
    WHERE name IN ('dir1', 'dir2')
),

ins_hier AS (
    INSERT INTO org_hierarchy (employee_id, manager_id, from_date, to_date)
    SELECT e_emp.id, e_mgr.id, d_from::DATE, d_to::DATE
    FROM (
        VALUES
            ('ahmd@gov.sy', NULL, '2018-01-10', NULL),
            ('omar@gov.sy', 'ahmd@gov.sy', '2019-03-15', NULL),
            ('zaid@gov.sy', 'omar@gov.sy',  '2020-06-01', NULL),
            ('amal@gov.sy', NULL, '2022-02-20', NULL),
            ('jana@gov.sy','amal@gov.sy','2024-09-01', NULL)
    ) AS v(emp_email, mgr_email, d_from, d_to)
    JOIN emp e_emp ON e_emp.email = v.emp_email
    LEFT JOIN emp e_mgr ON e_mgr.email = v.mgr_email
    WHERE NOT EXISTS (
        SELECT 1 FROM org_hierarchy h
        WHERE h.employee_id = e_emp.id AND h.to_date IS NULL
    )
    RETURNING id
),

ins_hist AS (
    INSERT INTO employee_directorate_history (employee_id, directorate_id, from_date, to_date)
    SELECT e.id, d.id, v.from_date::DATE, NULL
    FROM (
        VALUES
            ('ahmd@gov.sy', 'dir1', '2018-01-10'),
            ('omar@gov.sy',  'dir1', '2019-03-15'),
            ('zaid@gov.sy',  'dir1', '2020-06-01'),
            ('amal@gov.sy',     'dir2', '2022-02-20'),
            ('jana@gov.sy',    'dir2', '2024-09-01')
    ) AS v(email, dir_name, from_date)
    JOIN emp e ON e.email = v.email
    JOIN dirs d ON d.name = v.dir_name
    WHERE NOT EXISTS (
        SELECT 1 FROM employee_directorate_history h
        WHERE h.employee_id = e.id AND h.to_date IS NULL
    )
    RETURNING id
)
SELECT COUNT(*) AS inserted_history_rows FROM ins_hist;

INSERT INTO transactions (reference_number, directorate_id, created_by, status)
SELECT 'GOV-2026-0001', d.id, e.id, 'pending'
FROM directorates d
CROSS JOIN employee e
WHERE d.name = 'dir2'
  AND e.email = 'jana@gov.sy'
ON CONFLICT (reference_number) DO NOTHING;

INSERT INTO transaction_steps (transaction_id, employee_id, action_type, notes)
SELECT t.id, t.created_by, 'pending', 'create th transaction'
FROM transactions t
WHERE t.reference_number = 'GOV-2026-0001'
  AND NOT EXISTS (
      SELECT 1
      FROM transaction_steps ts
      WHERE ts.transaction_id = t.id
        AND ts.action_type = 'pending'
  );
  COMMIT;