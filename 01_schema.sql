
CREATE TABLE IF NOT EXISTS roles(

    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role TEXT NOT NULL UNIQUE check (trim(role) <> ''),
    name TEXT NOT NULL UNIQUE check (trim(name) <> ''),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS employee (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
     name TEXT NOT NULL check (trim(name) <> ''),
    email TEXT NOT NULL UNIQUE check (trim(email) <> ''),
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    hire_date DATE NOT NULL,
    end_date DATE DEFAULT NULL,
    role TEXT NOT NULL DEFAULT 'employee' REFERENCES roles(role) ON UPDATE CASCADE ON DELETE RESTRICT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_emp_dates CHECK( end_date IS NULL OR end_date >= hire_date)
    
);



CREATE TABLE IF NOT EXISTS org_hierarchy (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id INT NOT NULL REFERENCES employee(id) ON UPDATE CASCADE ON DELETE CASCADE,
    manager_id INT REFERENCES employee(id) ON UPDATE CASCADE ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    from_date DATE NOT NULL DEFAULT CURRENT_DATE,
    to_date DATE DEFAULT NULL,
    CONSTRAINT chk_manager CHECK (employee_id <> manager_id),
    CONSTRAINT chk_dates CHECK (to_date IS NULL OR to_date >= from_date)
    );

    CREATE UNIQUE INDEX IF NOT EXISTS uq_one_active_manager
     ON org_hierarchy (employee_id) WHERE to_date IS NULL;
     CREATE INDEX IF NOT EXISTS idx_manager_active ON org_hierarchy (manager_id) 
     WHERE to_date IS NULL;

     CREATE TABLE IF NOT EXISTS directorates(
        id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        name TEXT NOT NULL UNIQUE check (trim(name) <> ''),
        province TEXT NOT NULL,
        is_active BOOLEAN NOT NULL DEFAULT TRUE,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        transaction_count INT NOT NULL DEFAULT 0,
    
        CONSTRAINT chk_province CHECK (province IN ('Homs', 'Hama', 'Damascus', 'Idlib', 'Aleppo', 'Rif Dimashq', 'Latakia', 'Tartous', 'Daraa', 'Deir ez-Zor', 'Raqqa', 'Al-Hasakah', 'Quneitra', 'As-Suwayda'))
     );

     CREATE TABLE IF NOT EXISTS employee_directorate_history(
        id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        employee_id INT NOT NULL REFERENCES employee(id) ON DELETE RESTRICT,
        directorate_id INT NOT NULL REFERENCES directorates(id) ON DELETE RESTRICT,
        from_date DATE NOT NULL DEFAULT CURRENT_DATE,
        to_date DATE DEFAULT NULL,
        CONSTRAINT chk_emp_hist_dates CHECK (to_date IS NULL OR to_date>= from_date)
     );
     CREATE UNIQUE INDEX IF NOT EXISTS uq_emp_active 
     ON employee_directorate_history(employee_id)
     WHERE to_date IS NULL; 

     CREATE TABLE IF NOT EXISTS transactions(
        id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        reference_number TEXT NOT NULL UNIQUE check (trim(reference_number ) <> ''),
        directorate_id INT NOT NULL REFERENCES directorates(id) ON DELETE RESTRICT,
        created_by INT NOT NULL REFERENCES employee(id) ON DELETE RESTRICT,
        status TEXT NOT NULL DEFAULT 'pending' check (status IN('pending', 'in_review', 'approved', 'archived', 'rejected')),
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
     );

     CREATE INDEX IF NOT EXISTS idx_transactions_directorate_id ON transactions(directorate_id);
     CREATE INDEX IF NOT EXISTS idx_transactions_created_by ON transactions(created_by);

     CREATE TABLE IF NOT EXISTS transaction_steps(
        id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        transaction_id BIGINT NOT NULL REFERENCES transactions(id) ON DELETE RESTRICT,
        employee_id INT NOT NULL REFERENCES employee(id) ON DELETE RESTRICT,
        action_type TEXT NOT NULL check (action_type IN('pending', 'in_review', 'approved', 'archived', 'rejected')),
        notes TEXT DEFAULT NULL,
        acted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        
     );
     CREATE INDEX IF NOT EXISTS idx_transaction_steps_tx ON transaction_steps(transaction_id,acted_at);
     CREATE INDEX IF NOT EXISTS idx_transactions_steps_emp ON transaction_steps(employee_id);

     CREATE TABLE IF NOT EXISTS audit_logs(
        id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
        table_name TEXT NOT NULL,
        record_id TEXT NOT NULL,
        operation TEXT NOT NULL check(operation IN ('INSERT', 'UPDATE', 'DELETE')),
        old_data JSONB DEFAULT NULL,
        new_data JSONB DEFAULT NULL,
        changed_by TEXT NOT NULL DEFAULT CURRENT_USER,
        changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
     );
     CREATE INDEX IF NOT EXISTS idx_audit_logs_table_record 
     ON audit_logs(table_name, record_id, changed_at DESC);


  ALTER TABLE transactions
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();
