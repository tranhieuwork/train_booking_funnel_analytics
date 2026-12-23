-- =====================================================================
-- 08_validation.sql
-- Muc dich : Doi chieu so lieu cac bang fact truoc khi nap vao Power BI.
-- Neu ket qua khac ky vong, dung lai va kiem tra truoc khi sang buoc tiep theo.
-- =====================================================================

-- 1) fact_sessions
SELECT COUNT(*) AS sessions, COUNT(DISTINCT device_id) AS devices,
       SUM(f_route_view) AS a1, SUM(f_trip_select) AS a2, SUM(f_seat_select) AS a3,
       SUM(f_info_fill)  AS a4, SUM(f_pay_page)    AS a5
FROM analytics.fact_sessions;
-- Ky vong: 150.056 / 114.170 / 148.888 / 42.189 / 10.650 / 4.104 / 3.918

-- 2) fact_orders
SELECT COUNT(*) AS orders, SUM(f_success) AS successful,
       SUM(f_pay_page) AS pay_page_event, SUM(f_checkout) AS has_checkout
FROM analytics.fact_orders;
-- Ky vong: 4.887 / 2.561 / ~4.692 / 1.748

-- 3) Co cau ket cuc (tong phai bang so don)
SELECT outcome, COUNT(*) AS orders
FROM analytics.fact_orders GROUP BY 1 ORDER BY 1;
-- Ky vong: thanh cong 2.561, server huy 102, quay lai 1.045, bo ngang 1.179

-- 4) Moi ngay deu co trong dim_date (ca hai ket qua phai bang 0)
SELECT
 (SELECT COUNT(*) FROM analytics.fact_sessions s
    LEFT JOIN analytics.dim_date d ON d.date_key = s.session_date
   WHERE d.date_key IS NULL) AS sessions_outside_calendar,
 (SELECT COUNT(*) FROM analytics.fact_orders o
    LEFT JOIN analytics.dim_date d ON d.date_key = o.order_date
   WHERE d.date_key IS NULL) AS orders_outside_calendar;

-- 5) fact_trip_selections
SELECT COUNT(*) AS selections, COUNT(DISTINCT session_id) AS sessions,
       COUNT(*) FILTER (WHERE min_price IS NULL) AS null_price,
       COUNT(*) FILTER (WHERE total_nac IS NULL OR total_nac = 0) AS no_total_nac
FROM analytics.fact_trip_selections;
-- Ky vong: 82.429 / 42.189 / 65 / ~23.141

-- 6) Cac nhom da gan day du (khong co NULL ngoai y muon)
SELECT coupon_group, COUNT(*), ROUND(100.0 * AVG(f_success), 1) AS success_pct
FROM analytics.fact_orders GROUP BY 1 ORDER BY 1;
-- Ky vong: 3.799 (51,9) / 801 (65,4) / 287 (23,0)

SELECT price_band, COUNT(*), ROUND(100.0 * AVG(f_success), 1) AS success_pct
FROM analytics.fact_orders GROUP BY 1 ORDER BY 1;
-- Ky vong: 132 / 1.833 (54,9) / 1.094 (54,8) / 799 (49,3) / 457 (43,5) / 572 (41,4)

SELECT price_band, COUNT(*)
FROM analytics.fact_trip_selections WHERE selection_order = 1 GROUP BY 1 ORDER BY 1;
-- Ky vong: 24 / 10.076 / 8.860 / 9.176 / 6.113 / 7.940
