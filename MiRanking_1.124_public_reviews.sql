-- MiRanking 1.124: public-safe Global reviews and podium
-- Reviewable migration only. Do not apply to production without approval.
-- Each non-login owner is capability-specific; none owns its protected tables or bypasses RLS.
BEGIN;

-- Stop before changing schema when the inspected production schema differs from this migration's assumptions.
DO $preflight$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='public'
      AND c.relname IN ('social_reviews','profiles','social_scores','social_review_likes','social_review_dislikes','social_review_replies','social_user_roles','social_blocks','friendships','social_follows','social_lists','social_list_likes')
      AND NOT c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'Expected RLS to be enabled on every MiRanking social table.';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname IN ('miranking_public_reviews_reader','miranking_review_reactor','miranking_block_manager','miranking_public_lists_reader','miranking_list_reactor')) THEN
    RAISE EXCEPTION 'Dedicated RPC role name already exists; review its grants and memberships before continuing.';
  END IF;
  IF to_regprocedure('public.miranking_global_anime_ranking(integer,integer)') IS NULL
     OR to_regprocedure('public.miranking_get_shared_list(text)') IS NULL
     OR to_regprocedure('public.miranking_global_public_lists(text,integer)') IS NULL
     OR to_regprocedure('public.miranking_set_public_list_like(uuid,boolean)') IS NULL
     OR to_regprocedure('auth.uid()') IS NULL THEN
    RAISE EXCEPTION 'Required inspected ranking/auth functions are missing.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_policies WHERE schemaname='public' AND tablename='social_reviews' AND policyname='social_reviews_public_read')
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_policies WHERE schemaname='public' AND tablename='social_review_likes' AND policyname='social_review_likes_public_read')
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_policies WHERE schemaname='public' AND tablename='social_review_dislikes' AND policyname='social_dislikes_public_read')
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_policies WHERE schemaname='public' AND tablename='social_review_replies' AND policyname='social_review_replies_public_read')
     OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_policies WHERE schemaname='public' AND tablename='social_lists' AND policyname='social_lists_select_visible') THEN
    RAISE EXCEPTION 'Expected public-read policies differ from the inspected schema.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_blocks'
      AND i.relname='social_blocks_pkey' AND ix.indisunique
  ) THEN
    RAISE EXCEPTION 'Block table unique key differs from the inspected schema.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_list_likes'
      AND i.relname='social_list_likes_pkey' AND ix.indisunique
  ) THEN
    RAISE EXCEPTION 'Public list like key differs from the inspected schema.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_lists'
      AND i.relname='social_lists_token_key' AND ix.indisunique
  ) THEN
    RAISE EXCEPTION 'Shared-list tokens must be unique before enabling token lookups.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_reviews'
      AND i.relname='social_reviews_user_saga_unique' AND ix.indisunique
      AND pg_catalog.pg_get_indexdef(i.oid) ILIKE '%(user_id, saga_id)%'
  ) THEN
    RAISE EXCEPTION 'One review per user and saga is required by the existing review editor.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_review_likes'
      AND i.relname='social_review_likes_pkey' AND ix.indisunique
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_index ix
    JOIN pg_catalog.pg_class t ON t.oid=ix.indrelid
    JOIN pg_catalog.pg_class i ON i.oid=ix.indexrelid
    JOIN pg_catalog.pg_namespace n ON n.oid=t.relnamespace
    WHERE n.nspname='public' AND t.relname='social_review_dislikes'
      AND i.relname='social_review_dislikes_pkey' AND ix.indisunique
  ) THEN
    RAISE EXCEPTION 'Reaction table unique keys differ from the inspected schema.';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM (VALUES
      ('social_reviews','id'),('social_reviews','user_id'),('social_reviews','saga_id'),
      ('social_reviews','score'),('social_reviews','text'),('social_reviews','created_at'),
      ('social_reviews','updated_at'),('social_reviews','moderation_status'),
      ('profiles','id'),('profiles','username'),('profiles','display_name'),
      ('profiles','avatar'),('profiles','watched_count'),
      ('social_scores','user_id'),('social_scores','saga_id'),('social_scores','score'),
      ('social_review_likes','review_id'),('social_review_likes','user_id'),
      ('social_review_dislikes','review_id'),('social_review_dislikes','user_id'),
      ('social_review_replies','id'),('social_review_replies','review_id'),
      ('social_review_replies','user_id'),('social_review_replies','text'),
      ('social_user_roles','user_id'),('social_user_roles','role'),
      ('social_blocks','blocker_id'),('social_blocks','blocked_id'),('social_blocks','created_at'),
      ('friendships','requester_id'),('friendships','receiver_id'),
      ('social_follows','follower_id'),('social_follows','following_id'),
      ('social_lists','id'),('social_lists','token'),('social_lists','user_id'),
      ('social_lists','title'),('social_lists','description'),('social_lists','visibility'),
      ('social_lists','items'),('social_lists','created_at'),('social_lists','updated_at'),
      ('social_list_likes','list_id'),('social_list_likes','user_id')
    ) AS required(table_name,column_name)
    WHERE NOT EXISTS (
      SELECT 1 FROM information_schema.columns c
      WHERE c.table_schema='public'
        AND c.table_name=required.table_name
        AND c.column_name=required.column_name
    )
  ) THEN
    RAISE EXCEPTION 'One or more required MiRanking social columns are missing.';
  END IF;
END
$preflight$;

CREATE ROLE miranking_public_reviews_reader
  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
CREATE ROLE miranking_review_reactor
  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
CREATE ROLE miranking_block_manager
  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
CREATE ROLE miranking_public_lists_reader
  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
CREATE ROLE miranking_list_reactor
  NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;

GRANT USAGE ON SCHEMA public, auth TO miranking_public_reviews_reader, miranking_review_reactor, miranking_block_manager, miranking_public_lists_reader, miranking_list_reactor;
GRANT EXECUTE ON FUNCTION auth.uid() TO miranking_public_reviews_reader, miranking_review_reactor, miranking_block_manager, miranking_public_lists_reader, miranking_list_reactor;

-- Approved reviews are public. Keep the existing policy and owner policies;
-- restrict only the policy that currently makes every status visible to auth.
ALTER POLICY social_reviews_public_read ON public.social_reviews
  USING (moderation_status = 'approved');

-- Preserve private-status visibility for the row owner. No such SELECT policy existed.
CREATE POLICY social_reviews_select_own
  ON public.social_reviews FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- Keep existing policy objects while limiting related data for non-owners.
ALTER POLICY social_review_likes_public_read ON public.social_review_likes
  USING (user_id = auth.uid());

ALTER POLICY social_dislikes_public_read ON public.social_review_dislikes
  TO authenticated
  USING (user_id = auth.uid());

-- Reactions are read through aggregate RPCs; clients may inspect their own row
-- only and must use the serialized RPC for mutations.
REVOKE INSERT, UPDATE, DELETE ON TABLE
  public.social_review_likes,
  public.social_review_dislikes
FROM authenticated;

ALTER POLICY social_review_replies_public_read ON public.social_review_replies
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_replies.review_id
        AND (r.moderation_status = 'approved' OR r.user_id = auth.uid())
    )
  );

-- anon has legacy table grants that RLS cannot constrain for TRUNCATE.
-- Private social tables are available through the narrow RPCs below. Public-list SELECT remains RLS-filtered.
REVOKE ALL PRIVILEGES ON TABLE
  public.social_reviews,
  public.profiles,
  public.social_scores,
  public.social_review_likes,
  public.social_review_dislikes,
  public.social_review_replies,
  public.social_user_roles,
  public.social_blocks,
  public.friendships,
  public.social_follows,
  public.social_lists,
  public.social_list_likes
FROM anon;
REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLE
  public.social_reviews,
  public.profiles,
  public.social_scores,
  public.social_review_likes,
  public.social_review_dislikes,
  public.social_review_replies,
  public.social_user_roles,
  public.social_blocks,
  public.friendships,
  public.social_follows,
  public.social_lists,
  public.social_list_likes
FROM anon, authenticated;


-- Global public lists also avoid the legacy postgres/BYPASSRLS RPC owner.
GRANT SELECT (id, token, user_id, title, description, visibility, items, created_at)
  ON public.social_lists TO miranking_public_lists_reader;
GRANT SELECT (id, username, display_name, avatar)
  ON public.profiles TO miranking_public_lists_reader;
GRANT SELECT (list_id, user_id)
  ON public.social_list_likes TO miranking_public_lists_reader;

CREATE POLICY miranking_public_lists_reader_public_lists
  ON public.social_lists FOR SELECT TO miranking_public_lists_reader
  USING (visibility = 'public');
CREATE POLICY miranking_public_lists_reader_shared_lists
  ON public.social_lists FOR SELECT TO miranking_public_lists_reader
  USING (visibility = 'link');
CREATE POLICY miranking_public_lists_reader_profiles
  ON public.profiles FOR SELECT TO miranking_public_lists_reader
  USING (EXISTS (
    SELECT 1 FROM public.social_lists AS l
    WHERE l.user_id = profiles.id AND l.visibility IN ('public','link')
  ));
CREATE POLICY miranking_public_lists_reader_likes
  ON public.social_list_likes FOR SELECT TO miranking_public_lists_reader
  USING (EXISTS (
    SELECT 1 FROM public.social_lists AS l
    WHERE l.id = social_list_likes.list_id AND l.visibility = 'public'
  ));
GRANT SELECT (blocker_id, blocked_id)
  ON public.social_blocks TO miranking_public_lists_reader;
CREATE POLICY miranking_public_lists_reader_blocks
  ON public.social_blocks FOR SELECT TO miranking_public_lists_reader
  USING (blocker_id = auth.uid() OR blocked_id = auth.uid());

GRANT SELECT (id, user_id, visibility)
  ON public.social_lists TO miranking_list_reactor;
GRANT SELECT (list_id, user_id), INSERT (list_id, user_id), DELETE
  ON public.social_list_likes TO miranking_list_reactor;
CREATE POLICY miranking_list_reactor_public_lists
  ON public.social_lists FOR SELECT TO miranking_list_reactor
  USING (visibility = 'public');
CREATE POLICY miranking_list_reactor_likes_read
  ON public.social_list_likes FOR SELECT TO miranking_list_reactor
  USING (EXISTS (
    SELECT 1 FROM public.social_lists AS l
    WHERE l.id = social_list_likes.list_id AND l.visibility = 'public'
  ));
CREATE POLICY miranking_list_reactor_likes_insert
  ON public.social_list_likes FOR INSERT TO miranking_list_reactor
  WITH CHECK (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_lists AS l
      WHERE l.id = social_list_likes.list_id AND l.visibility = 'public'
    )
  );
CREATE POLICY miranking_list_reactor_likes_delete
  ON public.social_list_likes FOR DELETE TO miranking_list_reactor
  USING (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_lists AS l
      WHERE l.id = social_list_likes.list_id AND l.visibility = 'public'
    )
  );
GRANT SELECT (blocker_id, blocked_id)
  ON public.social_blocks TO miranking_list_reactor;
CREATE POLICY miranking_list_reactor_blocks
  ON public.social_blocks FOR SELECT TO miranking_list_reactor
  USING (blocker_id = auth.uid() OR blocked_id = auth.uid());

-- Return only the public list fields used by Global. Drop/recreate is required
-- because the old TABLE result exposed token and owner UUID columns.
DROP FUNCTION public.miranking_global_public_lists(text, integer);
CREATE FUNCTION public.miranking_global_public_lists(
  p_sort text DEFAULT 'likes',
  p_limit integer DEFAULT 80
)
RETURNS TABLE (
  id uuid,
  title text,
  description text,
  visibility text,
  items jsonb,
  created_at timestamptz,
  likes_count bigint,
  liked_by_me boolean,
  owned_by_me boolean,
  username text,
  display_name text,
  avatar text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    l.id,
    l.title,
    l.description,
    l.visibility,
    coalesce(l.items::jsonb, '[]'::jsonb),
    l.created_at,
    count(lk.user_id)::bigint,
    coalesce(bool_or(lk.user_id = auth.uid()), false),
    coalesce(auth.uid() IS NOT NULL AND l.user_id = auth.uid(), false),
    p.username,
    p.display_name,
    p.avatar
  FROM public.social_lists AS l
  LEFT JOIN public.social_list_likes AS lk ON lk.list_id = l.id
  LEFT JOIN public.profiles AS p ON p.id = l.user_id
  WHERE l.visibility = 'public'
    AND (auth.uid() IS NULL OR NOT EXISTS (
      SELECT 1 FROM public.social_blocks AS b
      WHERE (b.blocker_id = auth.uid() AND b.blocked_id = l.user_id)
         OR (b.blocker_id = l.user_id AND b.blocked_id = auth.uid())
    ))
  GROUP BY l.id, p.id
  ORDER BY
    CASE WHEN lower(coalesce(p_sort, 'likes')) = 'likes' THEN count(lk.user_id) END DESC NULLS LAST,
    l.created_at DESC
  LIMIT greatest(1, least(coalesce(p_limit, 80), 100));
$function$;


-- Resolve public/link lists by token without returning author UUIDs, tokens or
-- the social_lists composite row. Private lists use the owner's direct path.
DROP FUNCTION public.miranking_get_shared_list(text);
CREATE FUNCTION public.miranking_get_shared_list(p_token text)
RETURNS TABLE (
  list_id uuid,
  is_owner boolean,
  title text,
  description text,
  visibility text,
  items jsonb,
  created_at timestamptz,
  username text,
  display_name text,
  avatar text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    CASE WHEN auth.uid() IS NULL THEN NULL::uuid ELSE l.id END,
    coalesce(auth.uid() IS NOT NULL AND l.user_id = auth.uid(), false),
    l.title,
    l.description,
    l.visibility,
    coalesce(l.items::jsonb, '[]'::jsonb),
    l.created_at,
    p.username,
    p.display_name,
    p.avatar
  FROM public.social_lists AS l
  LEFT JOIN public.profiles AS p ON p.id = l.user_id
  WHERE length(coalesce(btrim(p_token), '')) BETWEEN 1 AND 128
    AND l.token = btrim(p_token)
    AND l.visibility IN ('public','link')
    AND (auth.uid() IS NULL OR NOT EXISTS (
      SELECT 1 FROM public.social_blocks AS b
      WHERE (b.blocker_id = auth.uid() AND b.blocked_id = l.user_id)
         OR (b.blocker_id = l.user_id AND b.blocked_id = auth.uid())
    ))
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.miranking_set_public_list_like(
  p_list_id uuid,
  p_liked boolean
)
RETURNS TABLE (liked boolean, likes_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
  v_owner uuid;
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'Sign in to like a list.' USING ERRCODE = '42501';
  END IF;

  SELECT l.user_id INTO v_owner
  FROM public.social_lists AS l
  WHERE l.id = p_list_id AND l.visibility = 'public';
  IF v_owner IS NULL THEN
    RAISE EXCEPTION 'Public list not found.' USING ERRCODE = '22023';
  END IF;
  IF v_owner = v_viewer THEN
    RAISE EXCEPTION 'You cannot like your own list.' USING ERRCODE = '42501';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.social_blocks AS b
    WHERE (b.blocker_id = v_viewer AND b.blocked_id = v_owner)
       OR (b.blocker_id = v_owner AND b.blocked_id = v_viewer)
  ) THEN
    RAISE EXCEPTION 'You cannot react to a list across a block.' USING ERRCODE = '42501';
  END IF;

  IF coalesce(p_liked, false) THEN
    INSERT INTO public.social_list_likes (list_id, user_id)
    VALUES (p_list_id, v_viewer)
    ON CONFLICT (list_id, user_id) DO NOTHING;
  ELSE
    DELETE FROM public.social_list_likes
    WHERE list_id = p_list_id AND user_id = v_viewer;
  END IF;

  RETURN QUERY
  SELECT
    EXISTS (
      SELECT 1 FROM public.social_list_likes AS lk
      WHERE lk.list_id = p_list_id AND lk.user_id = v_viewer
    ),
    (SELECT count(*)::bigint FROM public.social_list_likes AS lk WHERE lk.list_id = p_list_id);
END
$function$;

-- The reader can inspect only the columns required to construct safe projections.
GRANT SELECT (id, user_id, saga_id, score, text, created_at, moderation_status)
  ON public.social_reviews TO miranking_public_reviews_reader;
GRANT SELECT (id, username, display_name, avatar, watched_count)
  ON public.profiles TO miranking_public_reviews_reader;
GRANT SELECT (user_id, saga_id, score)
  ON public.social_scores TO miranking_public_reviews_reader;
GRANT SELECT (review_id, user_id)
  ON public.social_review_likes, public.social_review_dislikes
  TO miranking_public_reviews_reader;
GRANT SELECT (user_id, role)
  ON public.social_user_roles TO miranking_public_reviews_reader;
GRANT SELECT (blocker_id, blocked_id)
  ON public.social_blocks TO miranking_public_reviews_reader;

CREATE POLICY miranking_public_reviews_reader_approved
  ON public.social_reviews FOR SELECT TO miranking_public_reviews_reader
  USING (moderation_status = 'approved');
CREATE POLICY miranking_public_reviews_reader_scores
  ON public.social_scores FOR SELECT TO miranking_public_reviews_reader
  USING (true);
CREATE POLICY miranking_public_reviews_reader_profiles
  ON public.profiles FOR SELECT TO miranking_public_reviews_reader
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.user_id = profiles.id
        AND r.moderation_status = 'approved'
    )
    OR EXISTS (
      SELECT 1 FROM public.social_scores AS s
      WHERE s.user_id = profiles.id
        AND s.score IS NOT NULL
        AND s.score > 0
      GROUP BY s.user_id
      HAVING count(DISTINCT s.saga_id) >= 10
    )
  );
CREATE POLICY miranking_public_reviews_reader_likes
  ON public.social_review_likes FOR SELECT TO miranking_public_reviews_reader
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_likes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_public_reviews_reader_dislikes
  ON public.social_review_dislikes FOR SELECT TO miranking_public_reviews_reader
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_dislikes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_public_reviews_reader_badges
  ON public.social_user_roles FOR SELECT TO miranking_public_reviews_reader
  USING (
    role IN ('creator', 'moderator')
    AND (
      EXISTS (
        SELECT 1 FROM public.social_reviews AS r
        WHERE r.user_id = social_user_roles.user_id
          AND r.moderation_status = 'approved'
      )
      OR EXISTS (
        SELECT 1 FROM public.social_scores AS s
        WHERE s.user_id = social_user_roles.user_id
      )
    )
  );
CREATE POLICY miranking_public_reviews_reader_my_blocks
  ON public.social_blocks FOR SELECT TO miranking_public_reviews_reader
  USING (blocker_id = auth.uid() OR blocked_id = auth.uid());

CREATE OR REPLACE FUNCTION public.miranking_global_anime_ranking(p_min_votes integer DEFAULT 1, p_limit integer DEFAULT 50)
 RETURNS TABLE(saga_id text, score numeric, votes bigint)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
WITH eligible_users AS (
    -- Participan únicamente usuarios con al menos 10 sagas puntuadas.
    SELECT s.user_id
    FROM public.social_scores AS s
    WHERE s.score IS NOT NULL
      AND s.score > 0
      AND (
        auth.uid() IS NULL
        OR NOT EXISTS (
          SELECT 1 FROM public.social_blocks AS b
          WHERE (b.blocker_id = auth.uid() AND b.blocked_id = s.user_id)
             OR (b.blocker_id = s.user_id AND b.blocked_id = auth.uid())
        )
      )
    GROUP BY s.user_id
    HAVING COUNT(DISTINCT s.saga_id) >= 10
),
valid_reviews AS (
    -- Mismo criterio de insignias de MiRanking:
    -- solo aprobadas y 40 caracteres útiles.
    SELECT
        r.id AS review_id,
        r.user_id,
        r.saga_id
    FROM public.social_reviews AS r
    WHERE r.moderation_status = 'approved'
      AND LENGTH(
          REGEXP_REPLACE(COALESCE(r.text, ''), '[[:space:]]', '', 'g')
      ) >= 40
),
review_reactions AS (
    -- Las reacciones pertenecen a la opinión, no a una puntuación expuesta.
    SELECT
        vr.review_id,
        COUNT(DISTINCT l.user_id)::integer AS likes,
        COUNT(DISTINCT d.user_id)::integer AS dislikes
    FROM valid_reviews AS vr
    LEFT JOIN public.social_review_likes AS l
        ON l.review_id = vr.review_id
    LEFT JOIN public.social_review_dislikes AS d
        ON d.review_id = vr.review_id
    GROUP BY vr.review_id
),
user_opinions AS (
    SELECT
        vr.user_id,
        COUNT(*)::integer AS opinions
    FROM valid_reviews AS vr
    GROUP BY vr.user_id
),
user_metrics AS (
    SELECT
        eu.user_id,
        COALESCE(p.watched_count, 0)::integer AS watched,
        COALESCE(uo.opinions, 0)::integer AS opinions,
        EXISTS (
            SELECT 1
            FROM public.social_user_roles AS ur
            WHERE ur.user_id = eu.user_id
              AND ur.role = 'creator'
        ) AS is_creator
    FROM eligible_users AS eu
    LEFT JOIN public.profiles AS p
        ON p.id = eu.user_id
    LEFT JOIN user_opinions AS uo
        ON uo.user_id = eu.user_id
),
user_weights AS (
    SELECT
        um.user_id,
        CASE
            WHEN um.watched >= 1000 AND um.opinions >= 330 THEN 2.10
            WHEN um.watched >= 500  AND um.opinions >= 165 THEN 1.90
            WHEN um.watched >= 300  AND um.opinions >= 99  THEN 1.70
            WHEN um.watched >= 150  AND um.opinions >= 50  THEN 1.50
            WHEN um.watched >= 75   AND um.opinions >= 25  THEN 1.35
            WHEN um.watched >= 30   AND um.opinions >= 10  THEN 1.20
            WHEN um.watched >= 25   AND um.opinions >= 9   THEN 1.10
            ELSE 1.00
        END::numeric
        *
        CASE WHEN um.is_creator THEN 1.05 ELSE 1.00 END::numeric
        AS badge_weight
    FROM user_metrics AS um
),
base AS (
    SELECT
        s.user_id,
        s.saga_id::text AS saga_id,
        s.score::numeric AS score,
        uw.badge_weight,
        CASE WHEN vr.review_id IS NOT NULL THEN 1.05 ELSE 1.00 END::numeric
            AS opinion_weight,
        CASE
            WHEN vr.review_id IS NULL THEN 1.00::numeric
            ELSE
                CASE
                    WHEN COALESCE(rr.likes, 0) - COALESCE(rr.dislikes, 0) >= 0
                    THEN
                        1.0 + 0.5 * (
                            1.0 - EXP(
                                -0.08 * (
                                    COALESCE(rr.likes, 0) - COALESCE(rr.dislikes, 0)
                                )
                            )
                        )
                    ELSE
                        1.0 - 0.5 * (
                            1.0 - EXP(
                                -0.08 * ABS(
                                    COALESCE(rr.likes, 0) - COALESCE(rr.dislikes, 0)
                                )
                            )
                        )
                END
        END::numeric AS community_weight
    FROM public.social_scores AS s
    JOIN eligible_users AS eu
        ON eu.user_id = s.user_id
    JOIN user_weights AS uw
        ON uw.user_id = s.user_id
    LEFT JOIN valid_reviews AS vr
        ON vr.user_id = s.user_id
       AND vr.saga_id = s.saga_id
    LEFT JOIN review_reactions AS rr
        ON rr.review_id = vr.review_id
    WHERE s.score IS NOT NULL
      AND s.score > 0
),
grouped AS (
    SELECT
        b.saga_id,
        AVG(b.score) AS center,
        COUNT(*)::bigint AS votes
    FROM base AS b
    GROUP BY b.saga_id
    HAVING COUNT(*) >= GREATEST(COALESCE(p_min_votes, 1), 1)
),
weighted AS (
    SELECT
        b.saga_id,
        g.votes,
        b.score,
        EXP(-POWER((b.score - g.center) / 10.0, 2)) AS statistical_weight,
        b.badge_weight,
        b.opinion_weight,
        b.community_weight
    FROM base AS b
    JOIN grouped AS g
        ON g.saga_id = b.saga_id
),
ranked AS (
    SELECT
        w.saga_id,
        SUM(
            w.score
            * w.statistical_weight
            * w.badge_weight
            * w.opinion_weight
            * w.community_weight
        )
        /
        NULLIF(
            SUM(
                w.statistical_weight
                * w.badge_weight
                * w.opinion_weight
                * w.community_weight
            ),
            0
        ) AS score,
        MAX(w.votes)::bigint AS votes
    FROM weighted AS w
    GROUP BY w.saga_id
)
SELECT
    r.saga_id,
    ROUND(r.score, 4) AS score,
    r.votes
FROM ranked AS r
ORDER BY r.score DESC, r.votes DESC, r.saga_id ASC
LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200);
$function$;


-- The separate reactor role can mutate only the current user's reaction to
-- approved reviews. It has no login, membership, or access to profile fields.
GRANT SELECT (id, user_id, moderation_status)
  ON public.social_reviews TO miranking_review_reactor;
GRANT SELECT (blocker_id, blocked_id)
  ON public.social_blocks TO miranking_review_reactor;
GRANT SELECT (review_id, user_id), INSERT (review_id, user_id), DELETE
  ON public.social_review_likes, public.social_review_dislikes
  TO miranking_review_reactor;

CREATE POLICY miranking_review_reactor_approved_reviews
  ON public.social_reviews FOR SELECT TO miranking_review_reactor
  USING (moderation_status = 'approved');
CREATE POLICY miranking_review_reactor_my_blocks
  ON public.social_blocks FOR SELECT TO miranking_review_reactor
  USING (blocker_id = auth.uid() OR blocked_id = auth.uid());
CREATE POLICY miranking_review_reactor_likes_read
  ON public.social_review_likes FOR SELECT TO miranking_review_reactor
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_likes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_review_reactor_likes_insert
  ON public.social_review_likes FOR INSERT TO miranking_review_reactor
  WITH CHECK (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_likes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_review_reactor_likes_delete
  ON public.social_review_likes FOR DELETE TO miranking_review_reactor
  USING (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_likes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_review_reactor_dislikes_read
  ON public.social_review_dislikes FOR SELECT TO miranking_review_reactor
  USING (
    EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_dislikes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_review_reactor_dislikes_insert
  ON public.social_review_dislikes FOR INSERT TO miranking_review_reactor
  WITH CHECK (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_dislikes.review_id
        AND r.moderation_status = 'approved'
    )
  );
CREATE POLICY miranking_review_reactor_dislikes_delete
  ON public.social_review_dislikes FOR DELETE TO miranking_review_reactor
  USING (
    user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.social_reviews AS r
      WHERE r.id = social_review_dislikes.review_id
        AND r.moderation_status = 'approved'
    )
  );

-- Block management keeps its existing side effect while replacing bypass-RLS
-- owners with a role that can touch only the caller's block and relationship rows.
GRANT SELECT (blocker_id, blocked_id, created_at), INSERT (blocker_id, blocked_id), DELETE
  ON public.social_blocks TO miranking_block_manager;
GRANT SELECT (requester_id, receiver_id), DELETE
  ON public.friendships TO miranking_block_manager;
GRANT SELECT (follower_id, following_id), DELETE
  ON public.social_follows TO miranking_block_manager;

CREATE POLICY miranking_block_manager_blocks_read
  ON public.social_blocks FOR SELECT TO miranking_block_manager
  USING (blocker_id = auth.uid());
CREATE POLICY miranking_block_manager_blocks_insert
  ON public.social_blocks FOR INSERT TO miranking_block_manager
  WITH CHECK (blocker_id = auth.uid() AND blocked_id <> auth.uid());
CREATE POLICY miranking_block_manager_blocks_delete
  ON public.social_blocks FOR DELETE TO miranking_block_manager
  USING (blocker_id = auth.uid());
CREATE POLICY miranking_block_manager_friendships_delete
  ON public.friendships FOR DELETE TO miranking_block_manager
  USING (requester_id = auth.uid() OR receiver_id = auth.uid());
CREATE POLICY miranking_block_manager_friendships_read
  ON public.friendships FOR SELECT TO miranking_block_manager
  USING (requester_id = auth.uid() OR receiver_id = auth.uid());
CREATE POLICY miranking_block_manager_follows_delete
  ON public.social_follows FOR DELETE TO miranking_block_manager
  USING (follower_id = auth.uid() OR following_id = auth.uid());
CREATE POLICY miranking_block_manager_follows_read
  ON public.social_follows FOR SELECT TO miranking_block_manager
  USING (follower_id = auth.uid() OR following_id = auth.uid());

CREATE OR REPLACE FUNCTION public.miranking_get_my_blocks()
RETURNS TABLE (blocked_id uuid)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT b.blocked_id
  FROM public.social_blocks AS b
  WHERE b.blocker_id = auth.uid()
  ORDER BY b.created_at DESC;
$function$;

CREATE OR REPLACE FUNCTION public.miranking_block_user(p_blocked_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'No hay un usuario autenticado.' USING ERRCODE = '42501';
  END IF;
  IF p_blocked_id IS NULL OR p_blocked_id = v_viewer THEN
    RAISE EXCEPTION 'No se puede bloquear a este usuario.' USING ERRCODE = '22023';
  END IF;

  -- The social_blocks foreign key to auth.users confirms the target exists.
  INSERT INTO public.social_blocks(blocker_id, blocked_id)
  VALUES (v_viewer, p_blocked_id)
  ON CONFLICT (blocker_id, blocked_id) DO NOTHING;

  DELETE FROM public.friendships
  WHERE (requester_id = v_viewer AND receiver_id = p_blocked_id)
     OR (requester_id = p_blocked_id AND receiver_id = v_viewer);

  DELETE FROM public.social_follows
  WHERE (follower_id = v_viewer AND following_id = p_blocked_id)
     OR (follower_id = p_blocked_id AND following_id = v_viewer);
END
$function$;

CREATE OR REPLACE FUNCTION public.miranking_unblock_user(p_blocked_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'No hay un usuario autenticado.' USING ERRCODE = '42501';
  END IF;
  DELETE FROM public.social_blocks
  WHERE blocker_id = v_viewer AND blocked_id = p_blocked_id;
END
$function$;



GRANT CREATE ON SCHEMA public TO miranking_public_reviews_reader, miranking_review_reactor, miranking_block_manager, miranking_public_lists_reader, miranking_list_reactor;

CREATE OR REPLACE FUNCTION public.miranking_public_global_reviews(
  p_saga_ids text[],
  p_limit integer DEFAULT 10000
)
RETURNS TABLE (
  review_id uuid,
  author_id uuid,
  saga_id text,
  score numeric,
  review_text text,
  published_at timestamptz,
  username text,
  display_name text,
  avatar text,
  badge_rank text,
  badge_creator boolean,
  badge_moderator boolean,
  like_count integer,
  dislike_count integer,
  liked_by_me boolean,
  disliked_by_me boolean,
  likes_available boolean,
  dislikes_available boolean
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
  v_like_stats jsonb := '{}'::jsonb;
  v_dislike_stats jsonb := '{}'::jsonb;
  v_likes_available boolean := true;
  v_dislikes_available boolean := true;
  v_like_error_state text;
  v_dislike_error_state text;
BEGIN
  IF p_saga_ids IS NULL
     OR cardinality(p_saga_ids) < 1
     OR cardinality(p_saga_ids) > 50
     OR EXISTS (
       SELECT 1 FROM unnest(p_saga_ids) AS saga(value)
       WHERE saga.value IS NULL
          OR btrim(saga.value) = ''
          OR length(saga.value) > 200
     ) THEN
    RAISE EXCEPTION 'Lista de sagas inválida.' USING ERRCODE = '22023';
  END IF;

  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 10000 THEN
    RAISE EXCEPTION 'Límite de opiniones inválido.' USING ERRCODE = '22023';
  END IF;

  -- Auxiliary reaction failures stay separate from the opinion result.
  BEGIN
    WITH visible AS MATERIALIZED (
      SELECT r.id
      FROM public.social_reviews AS r
      WHERE r.saga_id = ANY (p_saga_ids)
        AND r.moderation_status = 'approved'
        AND (
          v_viewer IS NULL
          OR NOT EXISTS (
            SELECT 1 FROM public.social_blocks AS b
            WHERE (b.blocker_id = v_viewer AND b.blocked_id = r.user_id)
               OR (b.blocker_id = r.user_id AND b.blocked_id = v_viewer)
          )
        )
      ORDER BY r.created_at DESC, r.id
      LIMIT p_limit
    ),
    counts AS (
      SELECT l.review_id, count(*)::integer AS reaction_count,
             coalesce(bool_or(l.user_id = v_viewer), false) AS viewer_reacted
      FROM public.social_review_likes AS l
      JOIN visible AS v ON v.id = l.review_id
      GROUP BY l.review_id
    )
    SELECT coalesce(
      jsonb_object_agg(c.review_id::text,
        jsonb_build_object('count', c.reaction_count, 'mine', c.viewer_reacted)),
      '{}'::jsonb
    )
    INTO v_like_stats
    FROM counts AS c;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_like_error_state = RETURNED_SQLSTATE;
    RAISE WARNING 'MiRanking public review like aggregate failed (SQLSTATE %)', v_like_error_state;
    v_likes_available := false;
    v_like_stats := '{}'::jsonb;
  END;

  BEGIN
    WITH visible AS MATERIALIZED (
      SELECT r.id
      FROM public.social_reviews AS r
      WHERE r.saga_id = ANY (p_saga_ids)
        AND r.moderation_status = 'approved'
        AND (
          v_viewer IS NULL
          OR NOT EXISTS (
            SELECT 1 FROM public.social_blocks AS b
            WHERE (b.blocker_id = v_viewer AND b.blocked_id = r.user_id)
               OR (b.blocker_id = r.user_id AND b.blocked_id = v_viewer)
          )
        )
      ORDER BY r.created_at DESC, r.id
      LIMIT p_limit
    ),
    counts AS (
      SELECT d.review_id, count(*)::integer AS reaction_count,
             coalesce(bool_or(d.user_id = v_viewer), false) AS viewer_reacted
      FROM public.social_review_dislikes AS d
      JOIN visible AS v ON v.id = d.review_id
      GROUP BY d.review_id
    )
    SELECT coalesce(
      jsonb_object_agg(c.review_id::text,
        jsonb_build_object('count', c.reaction_count, 'mine', c.viewer_reacted)),
      '{}'::jsonb
    )
    INTO v_dislike_stats
    FROM counts AS c;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_dislike_error_state = RETURNED_SQLSTATE;
    RAISE WARNING 'MiRanking public review dislike aggregate failed (SQLSTATE %)', v_dislike_error_state;
    v_dislikes_available := false;
    v_dislike_stats := '{}'::jsonb;
  END;

  RETURN QUERY
  WITH visible AS MATERIALIZED (
    SELECT r.id, r.user_id, r.saga_id, r.score, r.text, r.created_at
    FROM public.social_reviews AS r
    WHERE r.saga_id = ANY (p_saga_ids)
      AND r.moderation_status = 'approved'
      AND (
        v_viewer IS NULL
        OR NOT EXISTS (
          SELECT 1 FROM public.social_blocks AS b
          WHERE (b.blocker_id = v_viewer AND b.blocked_id = r.user_id)
             OR (b.blocker_id = r.user_id AND b.blocked_id = v_viewer)
        )
      )
    ORDER BY r.created_at DESC, r.id
    LIMIT p_limit
  ),
  badge_counts AS (
    SELECT r.user_id,
           count(*) FILTER (
             WHERE length(regexp_replace(coalesce(r.text, ''), '[[:space:]]', '', 'g')) >= 40
           )::integer AS approved_long_reviews
    FROM public.social_reviews AS r
    JOIN (SELECT DISTINCT v.user_id FROM visible AS v) AS authors
      ON authors.user_id = r.user_id
    WHERE r.moderation_status = 'approved'
    GROUP BY r.user_id
  ),
  role_badges AS (
    SELECT ur.user_id,
           coalesce(bool_or(ur.role = 'creator'), false) AS is_creator,
           coalesce(bool_or(ur.role = 'moderator'), false) AS is_moderator
    FROM public.social_user_roles AS ur
    JOIN (SELECT DISTINCT v.user_id FROM visible AS v) AS authors
      ON authors.user_id = ur.user_id
    WHERE ur.role IN ('creator', 'moderator')
    GROUP BY ur.user_id
  )
  SELECT
    CASE WHEN v_viewer IS NULL THEN NULL::uuid ELSE v.id END,
    CASE WHEN v_viewer IS NULL THEN NULL::uuid ELSE v.user_id END,
    v.saga_id,
    v.score,
    v.text,
    v.created_at,
    p.username,
    p.display_name,
    p.avatar,
    CASE
      WHEN coalesce(p.watched_count, 0) >= 1000 AND coalesce(bc.approved_long_reviews, 0) >= 330 THEN 'master'
      WHEN coalesce(p.watched_count, 0) >= 500  AND coalesce(bc.approved_long_reviews, 0) >= 165 THEN 'ruby'
      WHEN coalesce(p.watched_count, 0) >= 300  AND coalesce(bc.approved_long_reviews, 0) >= 99  THEN 'diamond'
      WHEN coalesce(p.watched_count, 0) >= 150  AND coalesce(bc.approved_long_reviews, 0) >= 50  THEN 'platinum'
      WHEN coalesce(p.watched_count, 0) >= 75   AND coalesce(bc.approved_long_reviews, 0) >= 25  THEN 'gold'
      WHEN coalesce(p.watched_count, 0) >= 30   AND coalesce(bc.approved_long_reviews, 0) >= 10  THEN 'silver'
      WHEN coalesce(p.watched_count, 0) >= 25   AND coalesce(bc.approved_long_reviews, 0) >= 9   THEN 'bronze'
      ELSE 'iron'
    END,
    coalesce(rb.is_creator, false),
    coalesce(rb.is_moderator, false),
    coalesce((v_like_stats -> (v.id::text) ->> 'count')::integer, 0),
    coalesce((v_dislike_stats -> (v.id::text) ->> 'count')::integer, 0),
    coalesce((v_like_stats -> (v.id::text) ->> 'mine')::boolean, false),
    coalesce((v_dislike_stats -> (v.id::text) ->> 'mine')::boolean, false),
    v_likes_available,
    v_dislikes_available
  FROM visible AS v
  LEFT JOIN public.profiles AS p ON p.id = v.user_id
  LEFT JOIN badge_counts AS bc ON bc.user_id = v.user_id
  LEFT JOIN role_badges AS rb ON rb.user_id = v.user_id
  ORDER BY v.saga_id, v.created_at DESC, v.id;
END
$function$;

CREATE OR REPLACE FUNCTION public.miranking_public_global_podium(
  p_limit integer DEFAULT 10
)
RETURNS TABLE (
  username text,
  display_name text,
  avatar text,
  opinion_count integer
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
BEGIN
  IF p_limit IS NULL OR p_limit < 1 OR p_limit > 10 THEN
    RAISE EXCEPTION 'Límite del podio inválido.' USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  WITH counts AS (
    SELECT r.user_id, count(DISTINCT r.saga_id)::integer AS total
    FROM public.social_reviews AS r
    WHERE r.moderation_status = 'approved'
      AND (v_viewer IS NULL OR NOT EXISTS (
        SELECT 1 FROM public.social_blocks AS b
        WHERE (b.blocker_id = v_viewer AND b.blocked_id = r.user_id)
           OR (b.blocker_id = r.user_id AND b.blocked_id = v_viewer)
      ))
    GROUP BY r.user_id
  )
  SELECT p.username, p.display_name, p.avatar, c.total
  FROM counts AS c
  LEFT JOIN public.profiles AS p ON p.id = c.user_id
  ORDER BY c.total DESC, coalesce(p.username, ''), c.user_id
  LIMIT p_limit;
END
$function$;

CREATE OR REPLACE FUNCTION public.miranking_toggle_global_review_reaction(
  p_review_id uuid,
  p_reaction text
)
RETURNS TABLE (
  liked_by_me boolean,
  disliked_by_me boolean,
  like_count integer,
  dislike_count integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_viewer uuid := auth.uid();
  v_author uuid;
  v_existing boolean;
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'Se requiere una sesión autenticada.' USING ERRCODE = '42501';
  END IF;
  IF p_review_id IS NULL OR p_reaction IS NULL OR p_reaction NOT IN ('like', 'dislike') THEN
    RAISE EXCEPTION 'Reacción inválida.' USING ERRCODE = '22023';
  END IF;

  SELECT r.user_id INTO v_author
  FROM public.social_reviews AS r
  WHERE r.id = p_review_id AND r.moderation_status = 'approved';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'La opinión no está disponible.' USING ERRCODE = '22023';
  END IF;
  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(p_review_id::text || ':' || v_viewer::text, 0)
  );

  IF EXISTS (
    SELECT 1 FROM public.social_blocks AS b
    WHERE (b.blocker_id = v_viewer AND b.blocked_id = v_author)
       OR (b.blocker_id = v_author AND b.blocked_id = v_viewer)
  ) THEN
    RAISE EXCEPTION 'No se puede reaccionar a una opinión de un usuario bloqueado.'
      USING ERRCODE = '42501';
  END IF;

  IF p_reaction = 'like' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.social_review_likes AS l
      WHERE l.review_id = p_review_id AND l.user_id = v_viewer
    ) INTO v_existing;
    IF v_existing THEN
      DELETE FROM public.social_review_likes AS l
      WHERE l.review_id = p_review_id AND l.user_id = v_viewer;
    ELSE
      DELETE FROM public.social_review_dislikes AS d
      WHERE d.review_id = p_review_id AND d.user_id = v_viewer;
      INSERT INTO public.social_review_likes (review_id, user_id)
      VALUES (p_review_id, v_viewer)
      ON CONFLICT (review_id, user_id) DO NOTHING;
    END IF;
  ELSE
    SELECT EXISTS (
      SELECT 1 FROM public.social_review_dislikes AS d
      WHERE d.review_id = p_review_id AND d.user_id = v_viewer
    ) INTO v_existing;
    IF v_existing THEN
      DELETE FROM public.social_review_dislikes AS d
      WHERE d.review_id = p_review_id AND d.user_id = v_viewer;
    ELSE
      DELETE FROM public.social_review_likes AS l
      WHERE l.review_id = p_review_id AND l.user_id = v_viewer;
      INSERT INTO public.social_review_dislikes (review_id, user_id)
      VALUES (p_review_id, v_viewer)
      ON CONFLICT (review_id, user_id) DO NOTHING;
    END IF;
  END IF;

  RETURN QUERY
  SELECT
    EXISTS (SELECT 1 FROM public.social_review_likes AS l WHERE l.review_id = p_review_id AND l.user_id = v_viewer),
    EXISTS (SELECT 1 FROM public.social_review_dislikes AS d WHERE d.review_id = p_review_id AND d.user_id = v_viewer),
    (SELECT count(*)::integer FROM public.social_review_likes AS l WHERE l.review_id = p_review_id),
    (SELECT count(*)::integer FROM public.social_review_dislikes AS d WHERE d.review_id = p_review_id);
END
$function$;

GRANT miranking_public_reviews_reader TO CURRENT_USER;
ALTER FUNCTION public.miranking_global_anime_ranking(integer, integer)
  OWNER TO miranking_public_reviews_reader;
REVOKE miranking_public_reviews_reader FROM CURRENT_USER;

ALTER FUNCTION public.miranking_public_global_reviews(text[], integer)
  OWNER TO miranking_public_reviews_reader;
ALTER FUNCTION public.miranking_public_global_podium(integer)
  OWNER TO miranking_public_reviews_reader;
GRANT miranking_review_reactor TO CURRENT_USER;
ALTER FUNCTION public.miranking_toggle_global_review_reaction(uuid, text)
  OWNER TO miranking_review_reactor;
REVOKE miranking_review_reactor FROM CURRENT_USER;

GRANT miranking_public_lists_reader TO CURRENT_USER;
ALTER FUNCTION public.miranking_global_public_lists(text, integer) OWNER TO miranking_public_lists_reader;
ALTER FUNCTION public.miranking_get_shared_list(text) OWNER TO miranking_public_lists_reader;
REVOKE miranking_public_lists_reader FROM CURRENT_USER;

GRANT miranking_list_reactor TO CURRENT_USER;
ALTER FUNCTION public.miranking_set_public_list_like(uuid, boolean) OWNER TO miranking_list_reactor;
REVOKE miranking_list_reactor FROM CURRENT_USER;

GRANT miranking_block_manager TO CURRENT_USER;
ALTER FUNCTION public.miranking_get_my_blocks() OWNER TO miranking_block_manager;
ALTER FUNCTION public.miranking_block_user(uuid) OWNER TO miranking_block_manager;
ALTER FUNCTION public.miranking_unblock_user(uuid) OWNER TO miranking_block_manager;
REVOKE miranking_block_manager FROM CURRENT_USER;

REVOKE CREATE ON SCHEMA public FROM miranking_public_reviews_reader, miranking_review_reactor, miranking_block_manager, miranking_public_lists_reader, miranking_list_reactor;

REVOKE ALL ON FUNCTION public.miranking_global_anime_ranking(integer, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_public_global_reviews(text[], integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_public_global_podium(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_toggle_global_review_reaction(uuid, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_get_my_blocks() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_block_user(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_unblock_user(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_global_public_lists(text, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_get_shared_list(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.miranking_set_public_list_like(uuid, boolean) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.miranking_global_anime_ranking(integer, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_public_global_reviews(text[], integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_public_global_podium(integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_toggle_global_review_reaction(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_get_my_blocks() TO authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_block_user(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_unblock_user(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_global_public_lists(text, integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_get_shared_list(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_set_public_list_like(uuid, boolean) TO authenticated;

COMMIT;
