-- ============================================================================
-- Bonus Report C · "Your Recent Listening"
-- ============================================================================
-- Problem (before_plan.txt):
--   Index Scan Backward on idx_plays_played_at, checking user_id row by row.
--   It threw out 7,528 rows and used 7,621 buffers to return 50.
--   12.8 ms only because listener 1 is a heavy listener.
--   A light listener would make it scan much more.
--
-- Fix: no query change. The query only needs user_id, played_at and track_id.
--   The Report A index already holds all three:
--     - user_id = 1          -> matches the first index column
--     - ORDER BY played_at DESC LIMIT 50 -> read backward, stop at 50, no sort
--     - track_id             -> stored in the index, no table read
--   One index covers both A and C.
--
--   after_plan.txt: Index Only Scan Backward, 0 heap fetches,
--   4 index buffers. 12.8 ms -> 0.24 ms.
CREATE INDEX IF NOT EXISTS idx_plays_user_played_at_track
    ON plays (user_id, played_at) INCLUDE (track_id);
DROP INDEX IF EXISTS idx_plays_user_played_at;   -- covered by the index above
VACUUM ANALYZE plays;                            -- needed for index-only scans

-- Query (unchanged)
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;
