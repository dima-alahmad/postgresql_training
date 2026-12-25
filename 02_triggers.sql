CREATE OR REPLACE FUNCTION fn_set_updated_at()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
BEGIN
NEW.updated_at:= NOW();
RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_employee_set_updated_at ON employee;
CREATE TRIGGER trg_employee_set_updated_at
BEFORE UPDATE ON employee 
FOR EACH ROW
EXECUTE FUNCTION fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_org_hierarchy_set_updated_at ON org_hierarchy;
CREATE TRIGGER trg_org_hierarchy_set_updated_at
BEFORE UPDATE ON org_hierarchy
FOR EACH ROW
EXECUTE FUNCTION fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_directorates_set_updated_at ON directorates;
CREATE TRIGGER trg_directorates_set_updated_at
BEFORE UPDATE ON directorates
FOR EACH ROW
EXECUTE FUNCTION fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_transactions_set_updated_at ON transactions;
CREATE TRIGGER trg_transactions_set_updated_at
BEFORE UPDATE ON transactions
FOR EACH ROW
EXECUTE FUNCTION fn_set_updated_at();

CREATE OR REPLACE FUNCTION fn_sync_directors_transaction_count()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
IF TG_OP = 'INSERT' THEN
 UPDATE directorates SET transaction_count = transaction_count +1
    WHERE id = NEW.directorate_id;
    RETURN NEW;

    ELSIF TG_OP ='DELETE' THEN
    UPDATE directorates SET transaction_count = GREATEST(transaction_count -1,0)
    WHERE id = OLD.directorate_id;
    RETURN OLD;

    ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.directorate_id IS DISTINCT FROM OLD.directorate_id THEN
    UPDATE directorates SET transaction_count = GREATEST(transaction_count -1,0)
    WHERE id=OLD.directorate_id;
    UPDATE directorates SET transaction_count = transaction_count +1
    WHERE id = NEW.directorate_id;
    END IF;
    RETURN NEW;
    END  IF;
    RETURN NULL;
    END;
    $$;

    DROP TRIGGER IF EXISTS trg_sync_directors_transaction_count ON transactions;
CREATE TRIGGER trg_sync_directors_transaction_count
AFTER INSERT OR UPDATE OF directorate_id OR DELETE ON transactions
FOR EACH ROW
EXECUTE FUNCTION fn_sync_directors_transaction_count();

CREATE OR REPLACE FUNCTION fn_sync_transaction_status_from_steps()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
 v_tx_id BIGINT;
 v_newstatus TEXT;
 BEGIN
  v_tx_id := COALESCE(NEW.transaction_id, OLD.transaction_id);
  SELECT action_type INTO v_newstatus
  FROM transaction_steps
   WHERE transaction_id = v_tx_id
   ORDER BY acted_at DESC, id DESC
    LIMIT 1;
    UPDATE transactions
    SET status = COALESCE(v_newstatus, 'pending')
    WHERE id = v_tx_id;

   RETURN COALESCE(NEW,OLD);
   END;
   $$;

   DROP TRIGGER IF EXISTS trg_sync_transaction_status_from_steps ON transaction_steps;
   CREATE TRIGGER trg_sync_transaction_status_from_steps
   AFTER INSERT OR UPDATE  OF action_type, acted_at, transaction_id OR DELETE ON transaction_steps
   FOR EACH ROW
   EXECUTE FUNCTION fn_sync_transaction_status_from_steps();

CREATE OR REPLACE FUNCTION fn_lock_table()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
RAISE EXCEPTION '% is append only: % is not permitted', TG_TABLE_NAME, TG_OP
USING ERRCODE = '42501';
END;
$$;
DROP TRIGGER IF EXISTS trg_lock_transaction_steps ON transaction_steps;
CREATE TRIGGER trg_lock_transaction_steps
BEFORE UPDATE OR DELETE ON transaction_steps
FOR EACH ROW
EXECUTE FUNCTION fn_lock_table();
DROP TRIGGER IF EXISTS trg_lock_transaction_steps_stm ON transaction_steps;
CREATE TRIGGER trg_lock_transaction_steps_stm
BEFORE TRUNCATE ON transaction_steps
FOR EACH STATEMENT
EXECUTE FUNCTION fn_lock_table();

DROP TRIGGER IF EXISTS trg_lock_audit_logs ON audit_logs;
CREATE TRIGGER trg_lock_audit_logs
BEFORE UPDATE OR DELETE ON audit_logs
FOR EACH ROW
EXECUTE FUNCTION fn_lock_table();

DROP TRIGGER IF EXISTS trg_lock_audit_logs_stm ON audit_logs;
CREATE TRIGGER trg_lock_audit_logs_stm
BEFORE TRUNCATE ON audit_logs
FOR EACH STATEMENT
EXECUTE FUNCTION fn_lock_table();

CREATE OR REPLACE FUNCTION fn_audit_logs()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
v_record_id TEXT;
v_old_data JSONB;
v_new_data JSONB;
BEGIN
IF TG_OP = 'INSERT' THEN
v_new_data := to_jsonb(NEW);
v_record_id := COALESCE(v_new_data->> 'id', '');
INSERT INTO audit_logs(table_name, record_id, operation, old_data, new_data)
VALUES (TG_TABLE_NAME, v_record_id, TG_OP, NULL, v_new_data);
RETURN NEW;
ELSIF TG_OP ='UPDATE' THEN
v_old_data := to_jsonb(OLD);
v_new_data := to_jsonb(NEW);
v_record_id := COALESCE(v_new_data ->> 'id',v_old_data ->> 'id','');
INSERT INTO audit_logs(table_name, record_id, operation, old_data, new_data)
VALUES(TG_TABLE_NAME, v_record_id, TG_OP, v_old_data, v_new_data);
RETURN NEW;
ELSIF TG_OP = 'DELETE' THEN
v_old_data := to_jsonb(OLD);
v_record_id := COALESCE(v_old_data ->> 'id', '');
INSERT INTO audit_logs(table_name, record_id, operation, old_data, new_data)
VALUES(TG_TABLE_NAME, v_record_id, TG_OP, v_old_data, NULL);
RETURN OLD;
END IF;
RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_logs_emp ON employee;
CREATE TRIGGER trg_audit_logs_emp 
AFTER INSERT OR UPDATE OR DELETE ON employee
FOR EACH ROW
EXECUTE FUNCTION fn_audit_logs();

DROP TRIGGER IF EXISTS trg_audit_logs_hierarchy ON org_hierarchy;
CREATE TRIGGER trg_audit_logs_hierarchy 
AFTER INSERT OR UPDATE OR DELETE ON org_hierarchy
FOR EACH ROW
EXECUTE FUNCTION fn_audit_logs();

DROP TRIGGER IF EXISTS trg_audit_logs_directorates ON directorates;
CREATE TRIGGER trg_audit_logs_directorates 
AFTER INSERT OR UPDATE OR DELETE ON directorates
FOR EACH ROW
EXECUTE FUNCTION fn_audit_logs();

DROP TRIGGER IF EXISTS trg_audit_logs_transactions ON transactions;
CREATE TRIGGER trg_audit_logs_transactions 
AFTER INSERT OR UPDATE OR DELETE ON transactions
FOR EACH ROW
EXECUTE FUNCTION fn_audit_logs();

DROP TRIGGER IF EXISTS trg_audit_logs_transaction_steps ON transaction_steps;
CREATE TRIGGER trg_audit_logs_transaction_steps 
AFTER INSERT ON transaction_steps
FOR EACH ROW
EXECUTE FUNCTION fn_audit_logs();
