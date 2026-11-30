-- ============================================================================
-- Report A · "Your Top Songs This Year"
-- ============================================================================
-- Problem (before_plan.txt):
--   Parallel Seq Scan read all 3M rows to find about 10K.
--   idx_plays_played_at didn't help. 2025 is half the table.
--   The useful filter is user_id = 1, and it had no index.
--
-- Fix: no query change. Add a composite index.
--   user_id goes first (equality), played_at second (range).
--   One listener's year is then one range in the index.
--
-- Step 1 (after_plan.txt, first plan): 125 ms -> 24 ms.
--   The index found the rows in 41 buffers.
--   The heap scan still hit 10,122 blocks for 10,134 rows.
--   A listeners plays are spread all over the table.
CREATE INDEX idx_plays_user_played_at ON plays (user_id, played_at);

-- Step 2 (final, shared with Report C): add track_id to the index.
--   Now the query never reads the table.
--   after_plan.txt, second plan: Index Only Scan, 0 heap fetches,
--   61 buffers, 3.0 ms.
CREATE INDEX idx_plays_user_played_at_track
    ON plays (user_id, played_at) INCLUDE (track_id);
DROP INDEX idx_plays_user_played_at;   -- covered by the index above
VACUUM ANALYZE plays;                  -- needed for index-only scans

-- Query (unchanged)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;
