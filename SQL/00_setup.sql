-- =====================================================================
-- 00_setup.sql
-- Muc dich : Tao schema va bang raw chua du lieu event goc.
-- Chay     : 1 lan, truoc tat ca cac file khac.
-- Dau ra   : public.train_events_raw (398.121 dong), schema analytics
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS analytics;

-- Bang raw: cac cot thoi gian la TIMESTAMP (DATETIME trong data dictionary).
-- Cac cot JSON giu dang TEXT va duoc ep sang JSONB khi can.
CREATE TABLE IF NOT EXISTS public.train_events_raw (
    id                      BIGINT,
    device_id               TEXT,
    device_type             TEXT,
    product_type            TEXT,
    event_name              TEXT,
    screen_name             TEXT,
    event_time              TIMESTAMP,
    from_search_name        TEXT,
    to_search_name          TEXT,
    trip_search_date        TIMESTAMP,
    trip_search_type        TEXT,
    route_way               TEXT,
    adult_quantity          DOUBLE PRECISION,
    children_quantity       DOUBLE PRECISION,
    senior_quantity         DOUBLE PRECISION,
    student_quantity        DOUBLE PRECISION,
    union_member_quantity   DOUBLE PRECISION,
    trip_departure_time     TIMESTAMP,
    trip_arrival_time       TIMESTAMP,
    duration                DOUBLE PRECISION,
    trip_from_station_code  TEXT,
    trip_from_station_name  TEXT,
    trip_from_district      TEXT,
    trip_from_state         TEXT,
    trip_to_station_code    TEXT,
    trip_to_station_name    TEXT,
    trip_to_district        TEXT,
    trip_to_state           TEXT,
    product_trip            TEXT,   -- JSON dang chuoi
    sort                    TEXT,   -- JSON dang chuoi
    filter                  TEXT,   -- JSON dang chuoi
    route_page_result       TEXT,   -- JSON dang chuoi
    order_id                TEXT,
    transaction_status      TEXT,
    coupon_code             TEXT,
    coupon_status           TEXT
);

-- Nap du lieu tu CSV (chay trong psql, sua duong dan cho dung may):
--   \copy public.train_events_raw FROM 'data/raw/train_events.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
-- Hoac dung chuc nang Import cua DBeaver / pgAdmin.
