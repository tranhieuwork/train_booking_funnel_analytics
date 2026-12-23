-- =====================================================================
-- 02_sessionization.sql
-- Muc dich : Dung lai session vi du lieu khong co session_id.
-- Quy tac  : Cung device_id, 2 event cach nhau > 30 phut => session moi.
--            Event khong co device_id (4,1%) khong duoc gan session.
-- Dau ra   : Them cot session_id vao public.train_events_raw
-- Luu y    : Chay lai file nay se tinh lai session tu dau (idempotent).
-- =====================================================================

ALTER TABLE public.train_events_raw ADD COLUMN IF NOT EXISTS session_id TEXT;
UPDATE public.train_events_raw SET session_id = NULL;

UPDATE public.train_events_raw t
SET session_id = s.session_id
FROM (
  WITH x AS (
    SELECT id, device_id,
           NULLIF(TRIM(event_time::text), '')::timestamp AS ts
    FROM public.train_events_raw
    WHERE device_id IS NOT NULL
  ), y AS (
    SELECT id, device_id, ts,
           ts - LAG(ts) OVER (PARTITION BY device_id ORDER BY ts, id) AS gap
    FROM x
  ), z AS (
    SELECT id, device_id,
           SUM(CASE WHEN gap IS NULL OR gap > INTERVAL '30 minutes' THEN 1 ELSE 0 END)
             OVER (PARTITION BY device_id ORDER BY ts, id) AS session_num
    FROM y
  )
  SELECT id, device_id || '_' || session_num AS session_id
  FROM z
) s
WHERE t.id = s.id;

CREATE INDEX IF NOT EXISTS idx_train_raw_session ON public.train_events_raw (session_id);

-- Kiem tra: ky vong 381.761 events / 114.170 devices / 150.056 sessions
SELECT COUNT(*)                   AS events_with_session,
       COUNT(DISTINCT device_id)  AS devices,
       COUNT(DISTINCT session_id) AS sessions
FROM public.train_events_raw
WHERE session_id IS NOT NULL;
