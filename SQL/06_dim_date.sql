-- =====================================================================
-- 06_dim_date.sql
-- Muc dich : Bang lich, 1 dong = 1 ngay trong ky du lieu.
-- Dau ra   : analytics.dim_date (55 dong, 01/03/2026 - 24/04/2026)
-- =====================================================================

DROP TABLE IF EXISTS analytics.dim_date;
CREATE TABLE analytics.dim_date AS
SELECT d::date                             AS date_key,
       EXTRACT(YEAR  FROM d)::int          AS year,
       EXTRACT(MONTH FROM d)::int          AS month,
       EXTRACT(DAY   FROM d)::int          AS day,
       EXTRACT(ISODOW FROM d)::int         AS iso_dow,
       CASE EXTRACT(ISODOW FROM d)::int
         WHEN 1 THEN 'Thứ hai' WHEN 2 THEN 'Thứ ba' WHEN 3 THEN 'Thứ tư'
         WHEN 4 THEN 'Thứ năm' WHEN 5 THEN 'Thứ sáu' WHEN 6 THEN 'Thứ bảy'
         ELSE 'Chủ nhật' END               AS day_name,
       DATE_TRUNC('week', d)::date         AS week_start,
       (EXTRACT(ISODOW FROM d) >= 6)       AS is_weekend
FROM generate_series(DATE '2026-03-01', DATE '2026-04-24', INTERVAL '1 day') AS d;

ALTER TABLE analytics.dim_date ADD PRIMARY KEY (date_key);
