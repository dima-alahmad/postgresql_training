

```bat
set "PSQL=C:\Program Files\PostgreSQL\18\bin\psql.exe"
set "DB_NAME=DB_NAME"
set "FDW_PASS=YOUR_PASSWORD_HERE"


"%PSQL%" -U postgres -d postgres -v ON_ERROR_STOP=1 -c "SELECT 1;"
"%PSQL%" -U postgres -d postgres -c "CREATE DATABASE %DB_NAME%;"

"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 01_schema.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 02_triggers.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 03_seed.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 04_recursivefn.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 05_queries_joins.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -v fdw_password="%FDW_PASS%" -f 06_foreign_table.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 07_view.sql
"%PSQL%" -U postgres -d %DB_NAME% -v ON_ERROR_STOP=1 -f 08_test_views.sql
"%PSQL%" -U postgres -d %DB_NAME% -P pager=off -c "SELECT id, name, province, is_active, transaction_count, updated_at FROM ext_directorates ORDER BY id;"

```

"# task2" 
