-- Cheat Sheet 6: Monitoring & Troubleshooting
-- Cancel dulu sebelum terminate; pantau koneksi terhadap max_connections.

-- Query yang sedang berjalan > 30 detik
SELECT pid, usename, state, now() - query_start AS durasi, left(query, 60) AS query
  FROM pg_stat_activity
 WHERE state <> 'idle' AND now() - query_start > interval '30 seconds'
 ORDER BY durasi DESC;

-- SELECT pg_cancel_backend(12345);      -- batalkan query (sopan)
-- SELECT pg_terminate_backend(12345);   -- putus koneksi (paksa)

-- Jumlah koneksi vs batas
SELECT count(*) AS koneksi, current_setting('max_connections') AS maks
  FROM pg_stat_activity;

-- Ukuran database & 5 tabel terbesar
SELECT pg_size_pretty(pg_database_size(current_database()));
SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) AS ukuran
  FROM pg_statio_user_tables ORDER BY pg_total_relation_size(relid) DESC LIMIT 5;

-- Cache hit ratio (idealnya > 99%)
SELECT round(sum(blks_hit) * 100.0 / nullif(sum(blks_hit + blks_read), 0), 2)
  FROM pg_stat_database;
