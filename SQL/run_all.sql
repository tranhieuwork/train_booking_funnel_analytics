-- Chay toan bo pipeline trong psql:
--   psql -d vexere_train -f sql/run_all.sql
-- \ir = duong dan tuong doi so voi file nay.
\ir 00_setup.sql
-- (nap CSV vao public.train_events_raw truoc khi chay tiep, xem huong dan trong 00_setup.sql)
\ir 01_data_profiling.sql
\ir 02_sessionization.sql
\ir 03_stg_events.sql
\ir 04_fact_sessions.sql
\ir 05_fact_orders.sql
\ir 06_dim_date.sql
\ir 07_fact_trip_selections.sql
\ir 08_validation.sql
