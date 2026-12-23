-- =====================================================================
-- 01_data_profiling.sql
-- Muc dich : Hieu du lieu truoc khi phan tich. Chi doc, khong tao bang.
-- Dau ra   : Cac con so dung cho phan "Dataset Overview" va "Data Quality"
--            trong bao cao.
-- =====================================================================

-- 1. Quy mo dataset: dong, id duy nhat, device, order, so loai event
SELECT COUNT(*)                                AS total_rows,
       COUNT(DISTINCT id)                      AS unique_ids,
       COUNT(*) FILTER (WHERE id IS NULL)      AS null_ids,
       COUNT(DISTINCT device_id)               AS unique_devices,
       COUNT(DISTINCT order_id)                AS unique_orders,
       COUNT(DISTINCT event_name)              AS event_types
FROM public.train_events_raw;
-- Ky vong: 398.121 / 398.121 / 0 / 114.170 / 4.887 / 11

-- 2. Phan bo event
SELECT event_name,
       COUNT(*)                                                AS total_events,
       COUNT(DISTINCT device_id)                               AS unique_devices,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)      AS event_share_pct
FROM public.train_events_raw
GROUP BY event_name
ORDER BY total_events DESC;

-- 3. Event xuat hien o man hinh nao (view_load co o ca 3 man hinh)
SELECT event_name, screen_name,
       COUNT(*)                   AS total_events,
       COUNT(DISTINCT device_id)  AS unique_devices
FROM public.train_events_raw
GROUP BY event_name, screen_name
ORDER BY total_events DESC;

-- 4. Truong nao co du lieu o event nao (NULL theo thiet ke luong)
SELECT event_name,
       COUNT(*) AS total_events,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(route_page_result), '') IS NOT NULL) AS has_route_result,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(product_trip), '')      IS NOT NULL) AS has_product_trip,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(order_id), '')          IS NOT NULL) AS has_order_id,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(coupon_code), '')       IS NOT NULL) AS has_coupon_code,
       COUNT(*) FILTER (WHERE NULLIF(TRIM(coupon_status), '')     IS NOT NULL) AS has_coupon_status
FROM public.train_events_raw
GROUP BY event_name
ORDER BY total_events DESC;

-- 5. order_id xuat hien o screen/event nao
SELECT screen_name, event_name,
       COUNT(*)                                       AS total_rows,
       COUNT(order_id)                                AS rows_with_order_id,
       ROUND(100.0 * COUNT(order_id) / COUNT(*), 1)   AS pct_with_order_id
FROM public.train_events_raw
GROUP BY screen_name, event_name
ORDER BY screen_name, event_name;

-- 6. Gia tri thuc te cua transaction_status va coupon_status
SELECT event_name, transaction_status,
       COUNT(*) AS total_events, COUNT(DISTINCT order_id) AS unique_orders
FROM public.train_events_raw
WHERE transaction_status IS NOT NULL
GROUP BY event_name, transaction_status
ORDER BY total_events DESC;
-- Ket qua: chi co 'successful' -> khong co trang thai that bai trong du lieu.

SELECT event_name, coupon_status,
       COUNT(*) AS total_events, COUNT(DISTINCT order_id) AS unique_orders
FROM public.train_events_raw
WHERE coupon_status IS NOT NULL
GROUP BY event_name, coupon_status
ORDER BY total_events DESC;
-- Ket qua: chi co 'Success'.

-- 7. Dinh nghia "don thanh cong": checkout hay transaction_status?
SELECT COUNT(DISTINCT order_id) FILTER (WHERE event_name = 'checkout')               AS orders_with_checkout,      -- 1.748
       COUNT(DISTINCT order_id) FILTER (WHERE transaction_status = 'successful')     AS orders_successful          -- 2.561
FROM public.train_events_raw;

WITH o AS (
  SELECT order_id,
         MAX((event_name = 'checkout')::int)                    AS has_checkout,
         MAX((transaction_status = 'successful')::int)          AS is_successful
  FROM public.train_events_raw
  WHERE order_id IS NOT NULL
  GROUP BY order_id
)
SELECT has_checkout, is_successful, COUNT(*) AS orders,
       SUM(COUNT(*)) OVER () AS total_orders
FROM o
GROUP BY has_checkout, is_successful
ORDER BY has_checkout DESC, is_successful DESC;
-- ~54% don successful khong co event checkout => checkout bi thieu tracking,
-- nen dung transaction_status = 'successful' lam moc thanh cong.

-- 8. Kiem tra ngay di nam trong qua khu (trip_search_date < event_time)
SELECT COUNT(*) FILTER (WHERE trip_search_date::date < event_time::date) AS events_past_date,
       COUNT(*)                                                         AS total_events
FROM public.train_events_raw;
