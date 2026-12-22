-- KTOM REVIEW 2.3.1 | Compare the database catalog
-- Compare logical definitions, excluding Rails' environment metadata and extension internals.
WITH tables AS (
  SELECT oid, relname FROM pg_class
  WHERE relnamespace = 'public'::regnamespace AND relkind IN ('r','p')
    AND relname <> 'ar_internal_metadata'
), entries AS (
  SELECT 'columns ' || t.relname AS object,
         string_agg(a.attname || ' ' || format_type(a.atttypid,a.atttypmod) ||
           CASE WHEN a.attnotnull THEN ' NOT NULL' ELSE '' END ||
           coalesce(' DEFAULT ' || pg_get_expr(d.adbin,d.adrelid), ''), ', ' ORDER BY a.attnum) AS definition
  FROM tables t JOIN pg_attribute a ON a.attrelid = t.oid
  LEFT JOIN pg_attrdef d ON d.adrelid = t.oid AND d.adnum = a.attnum
  WHERE a.attnum > 0 AND NOT a.attisdropped GROUP BY t.relname
  UNION ALL
  SELECT 'key ' || t.relname || '.' || c.conname, pg_get_constraintdef(c.oid)
  FROM tables t JOIN pg_constraint c ON c.conrelid = t.oid WHERE c.contype IN ('f','p','u','c')
  UNION ALL
  SELECT 'index ' || i.indexname, i.indexdef
  FROM pg_indexes i JOIN tables t ON t.relname = i.tablename WHERE i.schemaname = 'public'
  UNION ALL
  SELECT 'sequence ' || s.sequencename, concat_ws(' ',s.data_type,s.start_value,s.min_value,
    s.max_value,s.increment_by,s.cycle,s.cache_size,t.relname || '.' || a.attname)
  FROM pg_sequences s
  LEFT JOIN pg_depend dep ON dep.objid = to_regclass('public.' || quote_ident(s.sequencename))
    AND dep.classid = 'pg_class'::regclass AND dep.deptype IN ('a','i')
  LEFT JOIN tables t ON t.oid = dep.refobjid
  LEFT JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = dep.refobjsubid
  WHERE s.schemaname = 'public'
  UNION ALL
  SELECT 'extension pg_trgm', extnamespace::regnamespace::text FROM pg_extension WHERE extname='pg_trgm'
)
SELECT object || ': ' || definition AS entry FROM entries ORDER BY object COLLATE "C"
