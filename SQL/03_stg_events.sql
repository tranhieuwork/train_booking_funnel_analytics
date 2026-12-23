-- =====================================================================
-- 03_stg_events.sql
-- Muc dich : View trung gian ep kieu mot lan, cac bang fact doc tu day.
-- Dau ra   : analytics.stg_events (VIEW)
-- Luu y    : KHONG nap view nay vao Power BI (qua lon, 398K dong event).
-- =====================================================================

CREATE OR REPLACE VIEW analytics.stg_events AS
SELECT id,
       device_id,
       session_id,
       order_id,
       event_name,
       screen_name,
       event_time,
       NULLIF(TRIM(trip_search_date::text), '')::timestamp AS trip_search_ts,
       trip_search_type,
       from_search_name,
       to_search_name,
       COALESCE(adult_quantity,0) + COALESCE(children_quantity,0) + COALESCE(senior_quantity,0)
         + COALESCE(student_quantity,0) + COALESCE(union_member_quantity,0) AS pax,
       transaction_status
FROM public.train_events_raw;
