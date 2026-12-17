-- Minimal Supabase-compatible schema snapshot for disposable PostgreSQL CI.
-- No production rows or project credentials are used by this bootstrap.
\set ON_ERROR_STOP on

CREATE ROLE anon NOLOGIN NOINHERIT;
CREATE ROLE authenticated NOLOGIN NOINHERIT;
CREATE SCHEMA auth;

CREATE TABLE auth.users (
  id uuid PRIMARY KEY,
  aud text,
  role text,
  email text,
  raw_user_meta_data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE FUNCTION auth.uid() RETURNS uuid
LANGUAGE sql STABLE
AS $$
  SELECT coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claim.sub',true),'')::uuid,
    nullif(pg_catalog.current_setting('request.jwt.claims',true)::jsonb->>'sub','')::uuid
  );
$$;
GRANT USAGE ON SCHEMA auth TO anon,authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO anon,authenticated;

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  username text,
  display_name text,
  bio text,
  avatar text,
  favorite_saga_id text,
  watched_count integer NOT NULL DEFAULT 0,
  updated_at timestamptz NOT NULL DEFAULT now(),
  hidden_gems jsonb NOT NULL DEFAULT '[]'::jsonb,
  last_viewed_at timestamptz,
  terms_accepted_at timestamptz
);

CREATE TABLE public.social_reviews (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  saga_id text NOT NULL,
  score numeric NOT NULL,
  text text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  moderation_status text NOT NULL DEFAULT 'approved',
  CONSTRAINT social_reviews_user_saga_unique UNIQUE (user_id,saga_id)
);

CREATE TABLE public.social_scores (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  saga_id text NOT NULL,
  score numeric NOT NULL,
  genres jsonb NOT NULL DEFAULT '[]'::jsonb,
  year integer,
  quarter integer,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id,saga_id)
);

CREATE TABLE public.social_review_likes (
  review_id uuid NOT NULL REFERENCES public.social_reviews(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (review_id,user_id)
);

CREATE TABLE public.social_review_dislikes (
  review_id uuid NOT NULL REFERENCES public.social_reviews(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (review_id,user_id)
);

CREATE TABLE public.social_review_replies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  review_id uuid NOT NULL REFERENCES public.social_reviews(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  text text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.social_user_roles (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  granted_by uuid REFERENCES auth.users(id),
  PRIMARY KEY (user_id,role)
);

CREATE TABLE public.social_blocks (
  blocker_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  blocked_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id,blocked_id)
);

CREATE TABLE public.friendships (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.social_follows (
  follower_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  following_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (follower_id,following_id)
);

CREATE TABLE public.social_lists (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  token text NOT NULL CONSTRAINT social_lists_token_key UNIQUE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  visibility text NOT NULL DEFAULT 'public',
  items jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.social_list_likes (
  list_id uuid NOT NULL REFERENCES public.social_lists(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (list_id,user_id)
);

CREATE INDEX social_review_likes_user_idx ON public.social_review_likes(user_id);
CREATE INDEX social_list_likes_list_id_idx ON public.social_list_likes(list_id);

-- Match the reviewed RLS state. The migration narrows these policies without
-- removing the authenticated user's own profile, review, or list operations.
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_scores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_review_likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_review_dislikes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_review_replies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_follows ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_lists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.social_list_likes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT TO authenticated USING (auth.uid()=id);
CREATE POLICY profiles_public_read ON public.profiles FOR SELECT TO authenticated USING (true);
CREATE POLICY profiles_self_insert ON public.profiles FOR INSERT TO authenticated WITH CHECK (id=auth.uid());
CREATE POLICY profiles_self_update ON public.profiles FOR UPDATE TO authenticated USING (id=auth.uid()) WITH CHECK (id=auth.uid());

CREATE POLICY social_reviews_public_read ON public.social_reviews FOR SELECT TO authenticated USING (true);
CREATE POLICY social_reviews_self_insert ON public.social_reviews FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_reviews_self_update ON public.social_reviews FOR UPDATE TO authenticated USING (user_id=auth.uid()) WITH CHECK (user_id=auth.uid());
CREATE POLICY social_reviews_self_delete ON public.social_reviews FOR DELETE TO authenticated USING (user_id=auth.uid());

CREATE POLICY social_scores_public_read ON public.social_scores FOR SELECT TO authenticated USING (true);
CREATE POLICY social_scores_select_own ON public.social_scores FOR SELECT TO authenticated USING (user_id=auth.uid());
CREATE POLICY social_scores_self_insert ON public.social_scores FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_scores_self_update ON public.social_scores FOR UPDATE TO authenticated USING (user_id=auth.uid()) WITH CHECK (user_id=auth.uid());
CREATE POLICY social_scores_self_delete ON public.social_scores FOR DELETE TO authenticated USING (user_id=auth.uid());

CREATE POLICY social_review_likes_public_read ON public.social_review_likes FOR SELECT TO authenticated USING (true);
CREATE POLICY social_review_likes_self_insert ON public.social_review_likes FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_review_likes_self_delete ON public.social_review_likes FOR DELETE TO authenticated USING (user_id=auth.uid());
CREATE POLICY social_dislikes_public_read ON public.social_review_dislikes FOR SELECT TO PUBLIC USING (true);
CREATE POLICY social_dislikes_self_insert ON public.social_review_dislikes FOR INSERT TO PUBLIC WITH CHECK (user_id=auth.uid());
CREATE POLICY social_dislikes_self_delete ON public.social_review_dislikes FOR DELETE TO PUBLIC USING (user_id=auth.uid());

CREATE POLICY social_review_replies_public_read ON public.social_review_replies FOR SELECT TO authenticated USING (true);
CREATE POLICY social_review_replies_self_insert ON public.social_review_replies FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_review_replies_self_update ON public.social_review_replies FOR UPDATE TO authenticated USING (user_id=auth.uid()) WITH CHECK (user_id=auth.uid());
CREATE POLICY social_review_replies_self_delete ON public.social_review_replies FOR DELETE TO authenticated USING (user_id=auth.uid());
CREATE POLICY social_user_roles_read_authenticated ON public.social_user_roles FOR SELECT TO authenticated USING (true);

CREATE POLICY friendships_participant_read ON public.friendships FOR SELECT TO authenticated USING (requester_id=auth.uid() OR receiver_id=auth.uid());
CREATE POLICY friendships_requester_insert ON public.friendships FOR INSERT TO authenticated WITH CHECK (requester_id=auth.uid());
CREATE POLICY friendships_participant_update ON public.friendships FOR UPDATE TO authenticated USING (requester_id=auth.uid() OR receiver_id=auth.uid()) WITH CHECK (requester_id=auth.uid() OR receiver_id=auth.uid());
CREATE POLICY friendships_participant_delete ON public.friendships FOR DELETE TO authenticated USING (requester_id=auth.uid() OR receiver_id=auth.uid());

CREATE POLICY social_follows_self_read ON public.social_follows FOR SELECT TO authenticated USING (follower_id=auth.uid());
CREATE POLICY social_follows_self_insert ON public.social_follows FOR INSERT TO authenticated WITH CHECK (follower_id=auth.uid());
CREATE POLICY social_follows_self_delete ON public.social_follows FOR DELETE TO authenticated USING (follower_id=auth.uid());

CREATE POLICY social_lists_select_visible ON public.social_lists FOR SELECT TO anon,authenticated USING (visibility='public' OR user_id=auth.uid());
CREATE POLICY social_lists_insert_owner ON public.social_lists FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_lists_update_owner ON public.social_lists FOR UPDATE TO authenticated USING (user_id=auth.uid()) WITH CHECK (user_id=auth.uid());
CREATE POLICY social_lists_delete_owner ON public.social_lists FOR DELETE TO authenticated USING (user_id=auth.uid());

CREATE POLICY social_list_likes_read_authenticated ON public.social_list_likes FOR SELECT TO authenticated USING (true);
CREATE POLICY social_list_likes_self_insert ON public.social_list_likes FOR INSERT TO authenticated WITH CHECK (user_id=auth.uid());
CREATE POLICY social_list_likes_self_delete ON public.social_list_likes FOR DELETE TO authenticated USING (user_id=auth.uid());

GRANT USAGE ON SCHEMA public TO anon,authenticated;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT SELECT ON public.profiles,public.social_lists TO anon;
GRANT REFERENCES,TRIGGER,TRUNCATE ON ALL TABLES IN SCHEMA public TO anon;

-- Existing signatures required by the migration preflight.
CREATE FUNCTION public.miranking_global_anime_ranking(p_min_votes integer DEFAULT 1,p_limit integer DEFAULT 50)
RETURNS TABLE(saga_id text,score numeric,votes bigint)
LANGUAGE sql SECURITY DEFINER SET search_path TO 'public'
AS $$ SELECT ''::text,0::numeric,0::bigint WHERE false $$;

CREATE FUNCTION public.miranking_global_public_lists(p_sort text DEFAULT 'likes',p_limit integer DEFAULT 80)
RETURNS TABLE(id uuid,user_id uuid,token text,title text,description text,visibility text,items jsonb,created_at timestamptz,likes_count bigint,liked_by_me boolean,username text,display_name text,avatar text)
LANGUAGE sql SECURITY DEFINER SET search_path TO 'public'
AS $$ SELECT l.id,l.user_id,l.token,l.title,l.description,l.visibility,l.items,l.created_at,0::bigint,false,NULL::text,NULL::text,NULL::text FROM public.social_lists AS l WHERE false $$;

CREATE FUNCTION public.miranking_get_shared_list(p_token text)
RETURNS SETOF public.social_lists
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public','auth','pg_temp'
AS $$ SELECT l FROM public.social_lists AS l WHERE l.token=NULLIF(btrim(p_token),'') LIMIT 1 $$;

CREATE FUNCTION public.miranking_set_public_list_like(p_list_id uuid,p_liked boolean)
RETURNS TABLE(liked boolean,likes_count bigint)
LANGUAGE sql SECURITY DEFINER SET search_path TO 'public'
AS $$ SELECT false,0::bigint $$;

GRANT EXECUTE ON FUNCTION public.miranking_global_anime_ranking(integer,integer) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_global_public_lists(text,integer) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_get_shared_list(text) TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.miranking_set_public_list_like(uuid,boolean) TO authenticated;
