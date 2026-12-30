-- Writes the en:crisps rows of the Open Food Facts Parquet export to rows.jsonl, in the
-- current folder. Run by bin/rebuild, which sets the variable parquet_url (signed CDN URL).
-- It only extracts: the rules are in EntryBuilder.

SET enable_progress_bar = false;
-- The signed CDN URL contains "filename*=", which DuckDB would read as a glob.
SET allow_asterisks_in_http_paths = true;

COPY (
  SELECT code, lang, product_name, brands, images, categories_tags, countries_tags
  FROM read_parquet(getvariable('parquet_url'))
  WHERE list_contains(categories_tags, 'en:crisps')
  -- The export can repeat a code: keep its latest version.
  QUALIFY row_number() OVER (PARTITION BY code ORDER BY last_modified_t DESC) = 1
) TO 'rows.jsonl' (FORMAT json);
