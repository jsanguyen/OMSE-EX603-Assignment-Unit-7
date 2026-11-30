-- ============================================================================
-- Every index I'm keeping (not counting primary keys from the DDL).
-- Running this on the starting point gives the final state.
-- ============================================================================

-- Reports A + C: user_id first, played_at second, track_id stored. Both run as index-only scans.
CREATE INDEX IF NOT EXISTS idx_plays_user_played_at_track
    ON plays (user_id, played_at) INCLUDE (track_id);

-- Report B: date range on bare played_at, stores user_id and duration. Skips the table.
CREATE INDEX IF NOT EXISTS idx_plays_played_at_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);

-- Dropped to avoid overlap:
--   idx_plays_played_at       -> same key as idx_plays_played_at_cover
--   idx_plays_user_played_at  -> covered by idx_plays_user_played_at_track
DROP INDEX IF EXISTS idx_plays_played_at;
DROP INDEX IF EXISTS idx_plays_user_played_at;

-- Update stats and the visibility map for index-only scans.
VACUUM ANALYZE plays;
