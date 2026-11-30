# Unit 7 Assignment | Cadence Performance Sprint

EX 603 · Data and Algorithms for Scalable Systems

**Team:** Jonathan Nguyen

**Database:** `ex603_data` (PostgreSQL 14.24). Unit 4 schema and data plus `load_data_unit7_scaleup.sql`. `plays` has 3,000,226 rows.

## Layout

| Path | Contents |
|---|---|
| `report_a/` | `before_plan.txt`, `fix.sql`, `after_plan.txt` |
| `report_b/` | `before_plan.txt`, `fix.sql`, `after_plan.txt` |
| `report_c_bonus/` | `before_plan.txt`, `fix.sql`, `after_plan.txt` |
| `indexes.sql` | Every index kept at the end of the sprint |
| `schema_recommendation.md` | Schema recommendation |

## Results

All plans are `EXPLAIN (ANALYZE, BUFFERS)` from my database. I ran each query once first to warm the cache. A and B show two after plans: the first step and the final version.

| Report | Before | After | Plan change |
|---|---|---|---|
| A: Top Songs This Year | 125 ms, ~22,000 buffers | step 1: 24 ms, 10,170 buffers<br>final: **3.0 ms, 61 buffers** | Seq Scan → Bitmap Heap Scan → Index Only Scan |
| B: Top Listeners This Month | 237 ms, ~23,600 buffers | step 1: 283 ms, ~22,760 buffers<br>final: **106 ms, 995 buffers** | Seq Scan → Bitmap Heap Scan → Index Only Scan |
| C: Recent Listening (bonus) | 12.8 ms, 7,667 buffers | **0.24 ms, 50 buffers** | Index Scan + filter → Index Only Scan Backward |

## Final indexes on `plays`

| Index | Used by |
|---|---|
| `plays_pkey (play_id)` | primary key |
| `idx_plays_user_played_at_track (user_id, played_at) INCLUDE (track_id)` | A and C |
| `idx_plays_played_at_cover (played_at) INCLUDE (user_id, play_duration_seconds)` | B (replaces `idx_plays_played_at`) |

## What I learned

- **Column order matters.** 
    - Equality column first and then range column second. One listeners plays become a single index range. C just reads it backard and stops at 50.
- **SARGable isn't enough by itself.** 
    - Fixing B's `DATE()` let it use the index and fixed the estimate. It wasnt faster though. Decembers plays are on almost every table page.
- **Covering indexes skip the table.** 
    - That was the main cost . `INCLUDE` plus `VACUUM` gave index-only scans with 0 heap fetches.
"# OMSE-EX603-Assignment-Unit-7" 
