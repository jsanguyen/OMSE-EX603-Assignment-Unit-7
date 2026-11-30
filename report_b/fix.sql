-- ============================================================================
-- Report B · "Top Listeners This Month"
-- ============================================================================
-- Problem (before_plan.txt):
--   DATE(p.played_at) wraps the indexed column in a function.
--   That makes it non-SARGable. idx_plays_played_at can't be used.
--   Result: Parallel Seq Scan of all 3M rows.
--   The estimate was also way off: 6,250 rows (x3 workers) vs ~123000 actual.
--
-- Fix part 1: compare the bare column with a half-open range.
--   DATE(ts) BETWEEN '2025-12-01' AND '2025-12-31'
--   means the same thing as
--   ts >= '2025-12-01' AND ts < '2026-01-01'
--   I checked: both return the same results.
--
--   after_plan.txt, first plan: Bitmap Index Scan on idx_plays_played_at.
--   Estimate is now accurate (120,902 vs 123,050).
--   It wasnt faster though (283 ms).
--   Decembers plays sit on 21,909 of 21,973 table pages.
--   It also lost the parallel workers.
--
-- Fix part 2: make the played_at index covering.
--   The scan reads just Decembers part of the index and skips the table.
--   It has the same key as idx_plays_played_at and replaces it.
--
--   after_plan.txt, second plan: Index Only Scan, 0 heap fetches.
--   482 buffers on plays (was ~22,000). 237 ms -> 106 ms.
--   Most of what's left is the HashAggregate over 41,901 listeners.
--   It spills to disk at the default work_mem (4MB).
CREATE INDEX idx_plays_played_at_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
DROP INDEX idx_plays_played_at;        -- same key, no longer needed
VACUUM ANALYZE plays;                  -- needed for index-only scans

-- Fixed query
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;
