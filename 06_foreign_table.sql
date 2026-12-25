CREATE EXTENSION IF NOT EXISTS postgres_fdw;
DROP FOREIGN TABLE IF EXISTS ext_directorates;
DROP USER MAPPING IF EXISTS FOR CURRENT_USER SERVER remot_db;
DROP SERVER IF EXISTS remot_db;
CREATE SERVER remot_db
FOREIGN DATA WRAPPER postgres_fdw
OPTIONS (host 'localhost', port '5432', dbname 'remot_db');

CREATE USER MAPPING FOR CURRENT_USER
SERVER remot_db
OPTIONS (user 'reader_user', password :'fdw_password');
CREATE FOREIGN TABLE ext_directorates (
    id                  INT         NOT NULL,
    name                TEXT        NOT NULL,
    province            TEXT        NOT NULL,
    transaction_count   INT         NOT NULL,
    is_active         BOOLEAN       NOT NULL DEFAULT TRUE,
    updated_at          TIMESTAMPTZ NOT NULL
)
SERVER remot_db
OPTIONS (schema_name 'public', table_name 'directorates');