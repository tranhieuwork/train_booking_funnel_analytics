-- =====================================================================
-- 04_fact_sessions.sql
-- Muc dich : 1 dong = 1 session. Dung cho phan hanh vi truoc khi dat ve.
-- Dau ra   : analytics.fact_sessions (150.056 dong)
-- Cot chinh:
--   f_*            co (0/1) session co thuc hien buoc tuong ung
--   max_step       buoc sau nhat dat duoc (1..7), max_step_label la nhan
--   lead_days      ngay di tru ngay tim (am = ngay di da qua)
--   lead_bucket    nhom lead_days
--   f_zero_result  session gap it nhat 1 lan ket qua rong (total_trip = 0)
-- =====================================================================

DROP TABLE IF EXISTS analytics.fact_sessions;
CREATE TABLE analytics.fact_sessions AS
WITH s AS (
  SELECT session_id,
         MIN(device_id)   AS device_id,
         MIN(event_time)  AS session_start,
         MAX(event_time)  AS session_end,
         COUNT(*)                  AS n_events,
         COUNT(DISTINCT order_id)  AS n_orders,

         MAX((screen_name='route'          AND event_name='view_load')::int)              AS f_route_view,
         MAX((screen_name='route'          AND event_name='trip_select')::int)            AS f_trip_select,
         MAX((screen_name='route'          AND event_name='seat_select')::int)            AS f_seat_select,
         MAX((screen_name='route'          AND event_name='information_fill')::int)       AS f_info_fill,
         MAX((screen_name='payment_method' AND event_name='view_load')::int)              AS f_pay_page,
         MAX((screen_name='payment_method' AND event_name='payment_method_select')::int)  AS f_method_select,
         MAX((screen_name='payment_result' AND event_name='view_load')::int)              AS f_result_view,
         COALESCE(MAX((transaction_status='successful')::int), 0)                         AS f_success,
         MAX((event_name='sort')::int)                                                    AS f_sort,
         MAX((event_name='filter_page_click')::int)                                       AS f_filter,

         MAX(CASE
               WHEN screen_name='payment_result' AND event_name='view_load'             THEN 7
               WHEN screen_name='payment_method' AND event_name='payment_method_select' THEN 6
               WHEN screen_name='payment_method' AND event_name='view_load'             THEN 5
               WHEN screen_name='route' AND event_name='information_fill'               THEN 4
               WHEN screen_name='route' AND event_name='seat_select'                    THEN 3
               WHEN screen_name='route' AND event_name='trip_select'                    THEN 2
               WHEN screen_name='route' AND event_name='view_load'                      THEN 1
               ELSE 0 END) AS max_step,

         MIN(trip_search_type) FILTER (WHERE screen_name='route' AND event_name='view_load') AS trip_search_type,
         MIN(from_search_name) FILTER (WHERE screen_name='route' AND event_name='view_load') AS from_name,
         MIN(to_search_name)   FILTER (WHERE screen_name='route' AND event_name='view_load') AS to_name,
         MAX(pax)              FILTER (WHERE screen_name='route' AND event_name='view_load') AS total_pax,
         (MIN(trip_search_ts) FILTER (WHERE screen_name='route' AND event_name='view_load'))::date
         - (MIN(event_time)   FILTER (WHERE screen_name='route' AND event_name='view_load'))::date AS lead_days
  FROM analytics.stg_events
  WHERE session_id IS NOT NULL
  GROUP BY session_id
),
zero_result AS (          -- session co it nhat 1 lan route/view_load tra ve 0 chuyen
  SELECT DISTINCT session_id
  FROM public.train_events_raw
  WHERE screen_name = 'route' AND event_name = 'view_load'
    AND route_page_result IS NOT NULL
    AND (route_page_result::jsonb ->> 'total_trip')::int = 0
)
SELECT s.*,
       s.session_start::date                                     AS session_date,
       EXTRACT(HOUR   FROM s.session_start)::int                 AS start_hour,
       EXTRACT(ISODOW FROM s.session_start)::int                 AS iso_dow,
       EXTRACT(EPOCH  FROM (s.session_end - s.session_start))::int AS duration_sec,
       CASE s.max_step
         WHEN 7 THEN '7. Xem kết quả thanh toán'
         WHEN 6 THEN '6. Chọn phương thức thanh toán'
         WHEN 5 THEN '5. Vào trang thanh toán'
         WHEN 4 THEN '4. Điền thông tin'
         WHEN 3 THEN '3. Chọn ghế'
         WHEN 2 THEN '2. Chọn chuyến'
         WHEN 1 THEN '1. Chỉ xem danh sách chuyến'
         ELSE        '0. Khác'
       END AS max_step_label,
       s.from_name || ' - ' || s.to_name AS route,
       CASE
         WHEN s.lead_days IS NULL THEN '0. unknown'
         WHEN s.lead_days < 0     THEN '1. past date'
         WHEN s.lead_days = 0     THEN '2. same day'
         WHEN s.lead_days <= 3    THEN '3. 1-3 days'
         WHEN s.lead_days <= 7    THEN '4. 4-7 days'
         WHEN s.lead_days <= 14   THEN '5. 8-14 days'
         WHEN s.lead_days <= 30   THEN '6. 15-30 days'
         ELSE                          '7. 30+ days'
       END AS lead_bucket,
       (z.session_id IS NOT NULL)::int AS f_zero_result
FROM s
LEFT JOIN zero_result z USING (session_id);

ALTER TABLE analytics.fact_sessions ADD PRIMARY KEY (session_id);
