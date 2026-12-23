-- =====================================================================
-- 05_fact_orders.sql
-- Muc dich : 1 dong = 1 don (order_id). Dung cho phan thanh toan, coupon, gia.
-- Dau ra   : analytics.fact_orders (4.887 dong)
-- Luu y    : Khong loc device_id vi mot so don co event nam o dong thieu device_id.
-- Cot chinh:
--   f_success      don co transaction_status = 'successful'
--   outcome        ket cuc suy ra tu dau vet tracking (khong phai ma loi chinh thuc)
--   order_max_step buoc sau nhat: 1 tao don, 2 vao trang TT, 3 chon method, 4 thanh cong
--   coupon_group   1. no_apply / 2. apply_with_code / 3. apply_no_code
--   min_price      gia niem yet thap nhat cua chuyen duoc chon (khong phai gia da tra)
-- =====================================================================

DROP TABLE IF EXISTS analytics.fact_orders;
CREATE TABLE analytics.fact_orders AS
WITH o AS (
  SELECT order_id,
         MIN(device_id)            AS device_id,
         MIN(event_time)           AS order_start,
         MAX(event_time)           AS order_end,
         COUNT(*)                  AS n_events,
         COUNT(DISTINCT session_id) AS n_sessions,
         MAX((screen_name='payment_method' AND event_name='view_load')::int) AS f_pay_page,
         MAX((event_name='payment_method_select')::int)                      AS f_method_select,
         MAX((event_name='coupon_apply')::int)                               AS f_coupon,
         COUNT(*) FILTER (WHERE event_name='coupon_apply')                   AS n_coupon_apply,
         MAX((event_name='checkout')::int)                                   AS f_checkout,
         MAX((event_name='back')::int)                                       AS f_back,
         MAX((event_name='server_cancel')::int)                              AS f_server_cancel,
         COALESCE(MAX((transaction_status='successful')::int), 0)            AS f_success
  FROM analytics.stg_events
  WHERE order_id IS NOT NULL
  GROUP BY order_id
),
coupon AS (               -- co bam ap ma / co ghi nhan ma hay khong
  SELECT order_id,
         BOOL_OR(event_name = 'coupon_apply') AS has_apply,
         BOOL_OR(coupon_code IS NOT NULL)     AS has_code
  FROM public.train_events_raw
  WHERE order_id IS NOT NULL
  GROUP BY order_id
),
first_trip AS (           -- product_trip dau tien cua don
  SELECT DISTINCT ON (order_id) order_id, product_trip::jsonb AS pj
  FROM public.train_events_raw
  WHERE order_id IS NOT NULL AND product_trip IS NOT NULL
  ORDER BY order_id, event_time, id
),
trip_price AS (           -- gia thap nhat trong cac hang cho
  SELECT order_id,
         (SELECT MIN(e.value::numeric)
          FROM jsonb_each_text(pj->'train_ticket_price') e
          WHERE e.value::numeric > 0) AS min_price
  FROM first_trip
),
pax AS (                  -- tong so hanh khach cua don
  SELECT order_id,
         COALESCE(MAX(adult_quantity),0) + COALESCE(MAX(children_quantity),0)
       + COALESCE(MAX(senior_quantity),0) + COALESCE(MAX(student_quantity),0)
       + COALESCE(MAX(union_member_quantity),0) AS pax_total
  FROM public.train_events_raw
  WHERE order_id IS NOT NULL
  GROUP BY order_id
),
base AS (
  SELECT o.*,
         o.order_start::date AS order_date,
         EXTRACT(EPOCH FROM (o.order_end - o.order_start))::int AS duration_sec,
         CASE WHEN o.f_success = 1       THEN '1. Thành công'
              WHEN o.f_server_cancel = 1 THEN '2. Server huỷ'
              WHEN o.f_back = 1          THEN '3. Quay lại (back)'
              ELSE                            '4. Bỏ ngang' END AS outcome,
         CASE WHEN o.f_success = 1       THEN 4
              WHEN o.f_method_select = 1 THEN 3
              WHEN o.f_pay_page = 1      THEN 2
              ELSE                            1 END AS order_max_step,
         CASE WHEN NOT c.has_apply THEN '1. no_apply'
              WHEN c.has_code      THEN '2. apply_with_code'
              ELSE                      '3. apply_no_code' END AS coupon_group,
         tp.min_price,
         px.pax_total
  FROM o
  LEFT JOIN coupon     c  USING (order_id)
  LEFT JOIN trip_price tp USING (order_id)
  LEFT JOIN pax        px USING (order_id)
)
SELECT base.*,
       CASE
         WHEN min_price IS NULL    THEN '0. unknown'
         WHEN min_price < 250000   THEN '1. under 250k'
         WHEN min_price < 500000   THEN '2. 250-500k'
         WHEN min_price < 750000   THEN '3. 500-750k'
         WHEN min_price < 1000000  THEN '4. 750k-1M'
         ELSE                           '5. 1M+'
       END AS price_band
FROM base;

ALTER TABLE analytics.fact_orders ADD PRIMARY KEY (order_id);
