-- =====================================================================
-- 07_fact_trip_selections.sql
-- Muc dich : 1 dong = 1 lan chon chuyen (route / trip_select), kem gia va cho trong.
-- Dau ra   : analytics.fact_trip_selections (82.429 dong, 42.189 sessions)
-- Phu thuoc: 04_fact_sessions.sql
-- Luu y    : min_price la gia niem yet thap nhat trong cac hang cho (NAC, NAM, NGM),
--            khong biet khach chon hang nao. occupancy_all = 1 - cho con / tong cho.
-- =====================================================================

DROP TABLE IF EXISTS analytics.fact_trip_selections;
CREATE TABLE analytics.fact_trip_selections AS
WITH t AS (
  SELECT id, session_id, event_time, from_search_name, to_search_name,
         trip_from_station_code, trip_to_station_code,
         trip_departure_time, duration, product_trip::jsonb AS p
  FROM public.train_events_raw
  WHERE screen_name = 'route' AND event_name = 'trip_select'
    AND product_trip IS NOT NULL AND session_id IS NOT NULL
),
b AS (
  SELECT id, session_id,
         event_time::date                            AS selection_date,
         EXTRACT(HOUR FROM event_time)::int          AS selection_hour,
         from_search_name || ' - ' || to_search_name AS route,
         trip_from_station_code, trip_to_station_code,
         EXTRACT(HOUR FROM trip_departure_time)::int AS departure_hour,
         duration,
         (p->'train_ticket_price'->>'NAC')::numeric   AS price_nac,
         (p->'train_ticket_price'->>'NAM')::numeric   AS price_nam,
         (p->'train_ticket_price'->>'NGM')::numeric   AS price_ngm,
         (p->'train_available_seat'->>'NAC')::numeric AS avail_nac,
         (p->'train_available_seat'->>'NAM')::numeric AS avail_nam,
         (p->'train_available_seat'->>'NGM')::numeric AS avail_ngm,
         (p->'train_total_seat'->>'NAC')::numeric     AS total_nac,
         (p->'train_total_seat'->>'NAM')::numeric     AS total_nam,
         (p->'train_total_seat'->>'NGM')::numeric     AS total_ngm,
         ROW_NUMBER() OVER (PARTITION BY session_id ORDER BY event_time, id) AS selection_order
  FROM t
),
c AS (
  SELECT b.*,
         LEAST(price_nac, price_nam, price_ngm) AS min_price,
         CASE WHEN total_nac > 0 THEN 1 - avail_nac / total_nac END AS occupancy_nac,
         CASE WHEN total_nam > 0 THEN 1 - avail_nam / total_nam END AS occupancy_nam,
         CASE WHEN total_ngm > 0 THEN 1 - avail_ngm / total_ngm END AS occupancy_ngm,
         s.f_seat_select, s.f_pay_page, s.f_success,
         CASE
           WHEN COALESCE(total_nac,0)+COALESCE(total_nam,0)+COALESCE(total_ngm,0) > 0
           THEN 1 - (COALESCE(avail_nac,0)+COALESCE(avail_nam,0)+COALESCE(avail_ngm,0))
                    / (COALESCE(total_nac,0)+COALESCE(total_nam,0)+COALESCE(total_ngm,0))
         END AS occupancy_all
  FROM b
  LEFT JOIN analytics.fact_sessions s USING (session_id)
)
SELECT c.*,
       CASE
         WHEN min_price IS NULL    THEN '0. unknown'
         WHEN min_price < 250000   THEN '1. under 250k'
         WHEN min_price < 500000   THEN '2. 250-500k'
         WHEN min_price < 750000   THEN '3. 500-750k'
         WHEN min_price < 1000000  THEN '4. 750k-1M'
         ELSE                           '5. 1M+'
       END AS price_band,
       CASE
         WHEN occupancy_all IS NULL THEN '0. unknown'
         WHEN occupancy_all < 0.25  THEN '1. under 25%'
         WHEN occupancy_all < 0.5   THEN '2. 25-50%'
         WHEN occupancy_all < 0.75  THEN '3. 50-75%'
         WHEN occupancy_all < 0.9   THEN '4. 75-90%'
         ELSE                            '5. 90%+'
       END AS occupancy_band
FROM c;
