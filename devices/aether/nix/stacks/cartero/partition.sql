-- Monthly partitioning for cartero's Postgres tables.
--
-- feed_entries and entry_embeddings are inheritance parents; rows live in
-- feed_entries_YYYY_MM / entry_embeddings_YYYY_MM children. Inheritance (rather
-- than declarative partitioning) is used because the app upserts with
-- ON CONFLICT (id), which a declarative partitioned table rejects since the
-- unique index would have to include the partition key. The BEFORE INSERT
-- triggers below route each row into its month child and keep upsert semantics.

SET ROLE cartero;

CREATE OR REPLACE FUNCTION public.cartero_ensure_month(m date) RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
  suffix text := to_char(m, 'YYYY_MM');
  start_ts timestamptz := (date_trunc('month', m)::timestamp AT TIME ZONE 'UTC');
  end_ts timestamptz := ((date_trunc('month', m) + interval '1 month')::timestamp AT TIME ZONE 'UTC');
  fe text := 'feed_entries_' || suffix;
  ee text := 'entry_embeddings_' || suffix;
BEGIN
  IF to_regclass('public.' || fe) IS NULL THEN
    EXECUTE format(
      'CREATE TABLE public.%I (CHECK (created_at >= %L AND created_at < %L)) INHERITS (public.feed_entries)',
      fe, start_ts, end_ts);
    EXECUTE format('CREATE UNIQUE INDEX ON public.%I (id)', fe);
    EXECUTE format('CREATE INDEX ON public.%I (created_at DESC)', fe);
    EXECUTE format('CREATE INDEX ON public.%I (published_at DESC)', fe);
    EXECUTE format('CREATE INDEX ON public.%I (source)', fe);
    EXECUTE format('CREATE INDEX ON public.%I USING gin (title_vector)', fe);
    EXECUTE format('CREATE INDEX ON public.%I USING gin (keyword_vector)', fe);
    EXECUTE format('CREATE INDEX ON public.%I USING gin (body_vector)', fe);
  END IF;

  IF to_regclass('public.' || ee) IS NULL THEN
    EXECUTE format(
      'CREATE TABLE public.%I (CHECK (created_at >= %L AND created_at < %L)) INHERITS (public.entry_embeddings)',
      ee, start_ts, end_ts);
    EXECUTE format('CREATE UNIQUE INDEX ON public.%I (id)', ee);
  END IF;
END
$$;

CREATE OR REPLACE FUNCTION public.cartero_feed_entries_insert() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  m date := date_trunc('month', NEW.created_at AT TIME ZONE 'UTC')::date;
  tbl text := 'feed_entries_' || to_char(m, 'YYYY_MM');
BEGIN
  UPDATE public.feed_entries SET
    title = NEW.title,
    link = NEW.link,
    description = NEW.description,
    content = NEW.content,
    author = NEW.author,
    image_url = NEW.image_url,
    comments_url = NEW.comments_url,
    matched_keywords = NEW.matched_keywords,
    published_at = NEW.published_at,
    hash = coalesce(NEW.hash, hash),
    entry_timestamp = coalesce(NEW.entry_timestamp, entry_timestamp)
  WHERE id = NEW.id;
  IF FOUND THEN
    RETURN NULL;
  END IF;

  IF to_regclass('public.' || tbl) IS NULL THEN
    PERFORM public.cartero_ensure_month(m);
  END IF;

  EXECUTE format(
    'INSERT INTO public.%I (id, title, link, description, content, author, source, image_url, matched_keywords, published_at, created_at, hash, entry_timestamp, comments_url)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14)', tbl)
    USING NEW.id, NEW.title, NEW.link, NEW.description, NEW.content, NEW.author, NEW.source,
          NEW.image_url, NEW.matched_keywords, NEW.published_at, NEW.created_at, NEW.hash,
          NEW.entry_timestamp, NEW.comments_url;
  RETURN NULL;
END
$$;

CREATE OR REPLACE FUNCTION public.cartero_entry_embeddings_insert() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
  m date := date_trunc('month', NEW.created_at AT TIME ZONE 'UTC')::date;
  tbl text := 'entry_embeddings_' || to_char(m, 'YYYY_MM');
BEGIN
  UPDATE public.entry_embeddings SET model = NEW.model, embedding = NEW.embedding WHERE id = NEW.id;
  IF FOUND THEN
    RETURN NULL;
  END IF;

  IF to_regclass('public.' || tbl) IS NULL THEN
    PERFORM public.cartero_ensure_month(m);
  END IF;

  EXECUTE format('INSERT INTO public.%I (id, model, embedding, created_at) VALUES ($1, $2, $3, $4)', tbl)
    USING NEW.id, NEW.model, NEW.embedding, NEW.created_at;
  RETURN NULL;
END
$$;

CREATE OR REPLACE FUNCTION public.cartero_maintain_partitions() RETURNS void
LANGUAGE plpgsql AS $$
DECLARE
  cur date := date_trunc('month', now() AT TIME ZONE 'UTC')::date;
  cutoff date := (date_trunc('month', now() AT TIME ZONE 'UTC') - interval '3 months')::date;
  r record;
BEGIN
  PERFORM public.cartero_ensure_month(cur);
  PERFORM public.cartero_ensure_month((cur + interval '1 month')::date);

  FOR r IN
    SELECT c.relname
    FROM pg_inherits i
    JOIN pg_class c ON c.oid = i.inhrelid
    JOIN pg_class p ON p.oid = i.inhparent
    JOIN pg_namespace n ON n.oid = p.relnamespace
    WHERE n.nspname = 'public'
      AND p.relname IN ('feed_entries', 'entry_embeddings')
      AND c.relname ~ '_(19|20)[0-9]{2}_[0-9]{2}$'
  LOOP
    IF to_date(replace(right(r.relname, 7), '_', ''), 'YYYYMM') < cutoff THEN
      EXECUTE format('DROP TABLE public.%I', r.relname);
    END IF;
  END LOOP;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE t.tgname = 'cartero_feed_entries_insert'
      AND c.relname = 'feed_entries'
      AND n.nspname = 'public'
  ) THEN
    CREATE TRIGGER cartero_feed_entries_insert
      BEFORE INSERT ON public.feed_entries
      FOR EACH ROW EXECUTE FUNCTION public.cartero_feed_entries_insert();
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM pg_trigger t
    JOIN pg_class c ON c.oid = t.tgrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE t.tgname = 'cartero_entry_embeddings_insert'
      AND c.relname = 'entry_embeddings'
      AND n.nspname = 'public'
  ) THEN
    CREATE TRIGGER cartero_entry_embeddings_insert
      BEFORE INSERT ON public.entry_embeddings
      FOR EACH ROW EXECUTE FUNCTION public.cartero_entry_embeddings_insert();
  END IF;
END
$$;

SELECT public.cartero_maintain_partitions();
