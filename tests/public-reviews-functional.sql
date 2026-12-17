-- Functional fixture suite for a disposable Supabase-compatible PostgreSQL database.
-- Apply MiRanking_1.124_public_reviews.sql first, then run with psql -v ON_ERROR_STOP=1.
-- Never run against production: this seeds auth/social tables, although the transaction
-- rolls every fixture back at the end. The runner must be able to SET ROLE.
BEGIN;

DO $fixture_preflight$
BEGIN
  IF EXISTS (SELECT 1 FROM auth.users WHERE id IN (
       'f1240000-0000-4000-8000-000000000001'::uuid,
       'f1240000-0000-4000-8000-000000000002'::uuid,
       'f1240000-0000-4000-8000-000000000003'::uuid,
       'f1240000-0000-4000-8000-000000000004'::uuid
     ))
     OR EXISTS (SELECT 1 FROM public.social_reviews WHERE id BETWEEN
       'f1240000-0000-4000-8000-000000000101'::uuid AND
       'f1240000-0000-4000-8000-000000000113'::uuid)
     OR EXISTS (SELECT 1 FROM public.social_lists WHERE id IN (
       'f1240000-0000-4000-8000-000000000201'::uuid,
       'f1240000-0000-4000-8000-000000000202'::uuid,
       'f1240000-0000-4000-8000-000000000203'::uuid
     ) OR token IN (
       'pr1-list-public-token-20261217-1',
       'pr1-list-link-token-20261217-1',
       'pr1-list-private-token-20261217-1'
     ))
     OR EXISTS (SELECT 1 FROM public.profiles WHERE username IN (
       'pr1fx1c8a_author_a','pr1fx1c8a_author_b',
       'pr1fx1c8a_viewer','pr1fx1c8a_reactor'
     )) THEN
    RAISE EXCEPTION 'Reserved fixture identifiers already exist; choose a fresh fixture range.';
  END IF;
END
$fixture_preflight$;

INSERT INTO auth.users (id,aud,role,email,raw_user_meta_data,created_at,updated_at) VALUES
  ('f1240000-0000-4000-8000-000000000001','authenticated','authenticated','pr1fx1c8a_a@example.invalid','{"username":"pr1fx1c8a_author_a"}'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000002','authenticated','authenticated','pr1fx1c8a_b@example.invalid','{"username":"pr1fx1c8a_author_b"}'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000003','authenticated','authenticated','pr1fx1c8a_viewer@example.invalid','{"username":"pr1fx1c8a_viewer"}'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000004','authenticated','authenticated','pr1fx1c8a_reactor@example.invalid','{"username":"pr1fx1c8a_reactor"}'::jsonb,now(),now());

-- An auth.users trigger may have created these rows already; upsert keeps fixtures repeatable.
INSERT INTO public.profiles
  (id,username,display_name,avatar,bio,watched_count,hidden_gems,last_viewed_at,terms_accepted_at)
VALUES
  ('f1240000-0000-4000-8000-000000000001','pr1fx1c8a_author_a','Fixture Author A','https://example.invalid/a.png','private bio fixture',25,'["private fixture"]'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000002','pr1fx1c8a_author_b','Fixture Author B','https://example.invalid/b.png','private bio fixture',0,'[]'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000003','pr1fx1c8a_viewer','Fixture Viewer','https://example.invalid/v.png','private bio fixture',0,'[]'::jsonb,now(),now()),
  ('f1240000-0000-4000-8000-000000000004','pr1fx1c8a_reactor','Fixture Reactor','https://example.invalid/r.png','private bio fixture',0,'[]'::jsonb,now(),now())
ON CONFLICT (id) DO UPDATE SET
  username=EXCLUDED.username,display_name=EXCLUDED.display_name,avatar=EXCLUDED.avatar,
  bio=EXCLUDED.bio,watched_count=EXCLUDED.watched_count,hidden_gems=EXCLUDED.hidden_gems,
  last_viewed_at=EXCLUDED.last_viewed_at,terms_accepted_at=EXCLUDED.terms_accepted_at;

-- Keep trigger behavior deterministic: insert fixtures without a caller JWT.
SELECT pg_catalog.set_config('request.jwt.claim.sub','',true);
SELECT pg_catalog.set_config('request.jwt.claims','{}',true);

INSERT INTO public.social_scores (user_id,saga_id,score)
SELECT f.user_id,
       CASE WHEN s.n=1 THEN 'fixture-ranking-1c8a00' ELSE 'fixture-score-'||s.n||'-1c8a00' END,
       f.score
FROM (VALUES
  ('f1240000-0000-4000-8000-000000000001'::uuid,80::numeric),
  ('f1240000-0000-4000-8000-000000000002'::uuid,90::numeric)
) AS f(user_id,score)
CROSS JOIN generate_series(1,10) AS s(n);

INSERT INTO public.social_user_roles (user_id,role)
VALUES ('f1240000-0000-4000-8000-000000000001','creator');

INSERT INTO public.social_reviews (id,user_id,saga_id,score,text,moderation_status,created_at,updated_at) VALUES
  ('f1240000-0000-4000-8000-000000000101','f1240000-0000-4000-8000-000000000001','fixture-ranking-1c8a00',80,repeat('a',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000102','f1240000-0000-4000-8000-000000000001','fixture-badge-1-1c8a00',80,repeat('b',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000103','f1240000-0000-4000-8000-000000000001','fixture-badge-2-1c8a00',80,repeat('c',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000104','f1240000-0000-4000-8000-000000000001','fixture-badge-3-1c8a00',80,repeat('d',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000105','f1240000-0000-4000-8000-000000000001','fixture-badge-4-1c8a00',80,repeat('e',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000106','f1240000-0000-4000-8000-000000000001','fixture-badge-5-1c8a00',80,repeat('f',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000107','f1240000-0000-4000-8000-000000000001','fixture-badge-6-1c8a00',80,repeat('g',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000108','f1240000-0000-4000-8000-000000000001','fixture-badge-7-1c8a00',80,repeat('h',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000109','f1240000-0000-4000-8000-000000000001','fixture-badge-8-1c8a00',80,repeat('i',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000110','f1240000-0000-4000-8000-000000000001','fixture-pending-1c8a00',80,repeat('p',42),'pending',now(),now()),
  ('f1240000-0000-4000-8000-000000000111','f1240000-0000-4000-8000-000000000001','fixture-rejected-1c8a00',80,repeat('r',42),'rejected',now(),now()),
  ('f1240000-0000-4000-8000-000000000112','f1240000-0000-4000-8000-000000000002','fixture-ranking-1c8a00',90,repeat('y',42),'approved',now(),now()),
  ('f1240000-0000-4000-8000-000000000113','f1240000-0000-4000-8000-000000000002','fixture-podium-b-1c8a00',90,repeat('z',42),'approved',now(),now());

INSERT INTO public.social_review_likes (review_id,user_id) VALUES
  ('f1240000-0000-4000-8000-000000000101','f1240000-0000-4000-8000-000000000003'),
  ('f1240000-0000-4000-8000-000000000101','f1240000-0000-4000-8000-000000000002');
INSERT INTO public.social_review_dislikes (review_id,user_id)
VALUES ('f1240000-0000-4000-8000-000000000101','f1240000-0000-4000-8000-000000000004');

INSERT INTO public.social_lists (id,token,user_id,title,description,visibility,items) VALUES
  ('f1240000-0000-4000-8000-000000000201','pr1-list-public-token-20261217-1','f1240000-0000-4000-8000-000000000001','Fixture public list','Public fixture','public','[{"saga_id":"fixture-ranking-1c8a00","name":"Fixture Anime"}]'::jsonb),
  ('f1240000-0000-4000-8000-000000000202','pr1-list-link-token-20261217-1','f1240000-0000-4000-8000-000000000002','Fixture link list','Link fixture','link','[]'::jsonb),
  ('f1240000-0000-4000-8000-000000000203','pr1-list-private-token-20261217-1','f1240000-0000-4000-8000-000000000002','Fixture private list','Private fixture','private','[]'::jsonb);
INSERT INTO public.social_list_likes (list_id,user_id)
VALUES ('f1240000-0000-4000-8000-000000000201','f1240000-0000-4000-8000-000000000002');

INSERT INTO public.friendships (requester_id,receiver_id,status) VALUES
  ('f1240000-0000-4000-8000-000000000003','f1240000-0000-4000-8000-000000000002','accepted'),
  ('f1240000-0000-4000-8000-000000000002','f1240000-0000-4000-8000-000000000003','accepted');
INSERT INTO public.social_follows (follower_id,following_id) VALUES
  ('f1240000-0000-4000-8000-000000000003','f1240000-0000-4000-8000-000000000002'),
  ('f1240000-0000-4000-8000-000000000002','f1240000-0000-4000-8000-000000000003');

-- Anonymous public projections, private-status denial, and token-only shared-list reads.
SET LOCAL ROLE anon;
SELECT pg_catalog.set_config('request.jwt.claim.sub','',true);
SELECT pg_catalog.set_config('request.jwt.claims','{}',true);
DO $anon_checks$
DECLARE v_count integer;
BEGIN
  BEGIN
    PERFORM 1 FROM public.social_reviews LIMIT 1;
    RAISE EXCEPTION 'anon unexpectedly read social_reviews directly';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    PERFORM 1 FROM public.profiles LIMIT 1;
    RAISE EXCEPTION 'anon unexpectedly read profiles directly';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  SELECT count(*) INTO v_count
  FROM public.miranking_public_global_reviews(
    ARRAY['fixture-ranking-1c8a00','fixture-pending-1c8a00','fixture-rejected-1c8a00'],100
  );
  IF v_count <> 2 THEN RAISE EXCEPTION 'anon expected 2 approved fixture reviews, got %',v_count; END IF;
  IF EXISTS (
    SELECT 1 FROM public.miranking_public_global_reviews(ARRAY['fixture-ranking-1c8a00'],100)
    WHERE review_id IS NOT NULL OR author_id IS NOT NULL
  ) THEN RAISE EXCEPTION 'anonymous review projection exposed a review or author ID'; END IF;
  IF EXISTS (
    SELECT 1 FROM public.miranking_public_global_reviews(
      ARRAY['fixture-ranking-1c8a00','fixture-pending-1c8a00','fixture-rejected-1c8a00'],100
    ) WHERE saga_id IN ('fixture-pending-1c8a00','fixture-rejected-1c8a00')
  ) THEN RAISE EXCEPTION 'anon received a pending or rejected review'; END IF;

  SELECT count(*) INTO v_count FROM public.miranking_global_public_lists('recent',100)
  WHERE id='f1240000-0000-4000-8000-000000000201'::uuid;
  IF v_count <> 1 THEN RAISE EXCEPTION 'public list RPC did not return its public fixture'; END IF;
  IF EXISTS (SELECT 1 FROM public.miranking_global_public_lists('recent',100)
      WHERE visibility <> 'public') THEN RAISE EXCEPTION 'global lists returned non-public rows'; END IF;
  SELECT count(*) INTO v_count FROM public.miranking_get_shared_list('pr1-list-link-token-20261217-1');
  IF v_count <> 1 THEN RAISE EXCEPTION 'anon could not read a link list by its token'; END IF;
  SELECT count(*) INTO v_count FROM public.miranking_get_shared_list('pr1-list-private-token-20261217-1');
  IF v_count <> 0 THEN RAISE EXCEPTION 'anon read a private list'; END IF;
  SELECT count(*) INTO v_count FROM public.social_lists WHERE visibility='link';
  IF v_count <> 0 THEN RAISE EXCEPTION 'anon enumerated link lists outside the token RPC'; END IF;
END
$anon_checks$;

-- Regression for miranking_get_shared_list's SELECT of the whole composite row.
-- PostgreSQL requires SELECT on every current column for this expression.
RESET ROLE;
SET LOCAL ROLE miranking_public_lists_reader;
DO $list_reader_checks$
DECLARE v_list public.social_lists%ROWTYPE; v_denied boolean := false;
BEGIN
  SELECT l INTO v_list FROM public.social_lists AS l
  WHERE l.token='pr1-list-link-token-20261217-1';
  IF v_list.id IS NULL OR v_list.title <> 'Fixture link list' THEN
    RAISE EXCEPTION 'column grants/RLS did not permit the shared-list whole-row select';
  END IF;
  BEGIN
    PERFORM p.bio FROM public.profiles AS p
    WHERE p.id='f1240000-0000-4000-8000-000000000001'::uuid;
  EXCEPTION WHEN insufficient_privilege THEN v_denied := true;
  END;
  IF NOT v_denied THEN RAISE EXCEPTION 'public-list reader accessed private profile bio'; END IF;
END
$list_reader_checks$;

-- Authenticated owner visibility, reactions, list likes, ranking, badges, and blocks.
RESET ROLE;
SET LOCAL ROLE authenticated;
SELECT pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000003',true);
SELECT pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000003","role":"authenticated"}',true);
DO $authenticated_checks$
DECLARE
  v_count integer;
  v_row record;
BEGIN
  SELECT count(*) INTO v_count FROM public.social_reviews
  WHERE id IN ('f1240000-0000-4000-8000-000000000110'::uuid,'f1240000-0000-4000-8000-000000000111'::uuid);
  IF v_count <> 0 THEN RAISE EXCEPTION 'third party read a pending/rejected review'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000001',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000001","role":"authenticated"}',true);
  SELECT count(*) INTO v_count FROM public.social_reviews
  WHERE id IN ('f1240000-0000-4000-8000-000000000110'::uuid,'f1240000-0000-4000-8000-000000000111'::uuid);
  IF v_count <> 2 THEN RAISE EXCEPTION 'author cannot read their own pending and rejected reviews'; END IF;
  SELECT count(*) INTO v_count FROM public.miranking_public_global_reviews(
    ARRAY['fixture-pending-1c8a00','fixture-rejected-1c8a00'],100
  );
  IF v_count <> 0 THEN RAISE EXCEPTION 'public review RPC returned a private moderation status'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000002',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000002","role":"authenticated"}',true);
  SELECT count(*) INTO v_count FROM public.social_reviews
  WHERE id IN ('f1240000-0000-4000-8000-000000000110'::uuid,'f1240000-0000-4000-8000-000000000111'::uuid);
  IF v_count <> 0 THEN RAISE EXCEPTION 'another authenticated user read private moderation statuses'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000003',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000003","role":"authenticated"}',true);
  SELECT * INTO v_row FROM public.miranking_public_global_reviews(ARRAY['fixture-ranking-1c8a00'],100)
  WHERE review_id='f1240000-0000-4000-8000-000000000101'::uuid;
  IF v_row.review_id IS NULL OR v_row.author_id IS NULL
     OR v_row.like_count <> 2 OR v_row.dislike_count <> 1
     OR v_row.liked_by_me IS DISTINCT FROM true OR v_row.disliked_by_me IS DISTINCT FROM false
     OR v_row.likes_available IS DISTINCT FROM true OR v_row.dislikes_available IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'authenticated reaction counts/identity are incorrect';
  END IF;
  IF v_row.badge_rank <> 'bronze' OR v_row.badge_creator IS DISTINCT FROM true
     OR v_row.badge_moderator IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'approved-review badge derivation is incorrect';
  END IF;

  SELECT * INTO v_row FROM public.miranking_toggle_global_review_reaction(
    'f1240000-0000-4000-8000-000000000101'::uuid,'dislike'
  );
  IF v_row.liked_by_me OR NOT v_row.disliked_by_me OR v_row.like_count <> 1 OR v_row.dislike_count <> 2 THEN
    RAISE EXCEPTION 'reaction switch from like to dislike is incorrect';
  END IF;
  SELECT * INTO v_row FROM public.miranking_toggle_global_review_reaction(
    'f1240000-0000-4000-8000-000000000101'::uuid,'dislike'
  );
  IF v_row.liked_by_me OR v_row.disliked_by_me OR v_row.like_count <> 1 OR v_row.dislike_count <> 1 THEN
    RAISE EXCEPTION 'reaction toggle-off is incorrect';
  END IF;

  SELECT * INTO v_row FROM public.miranking_global_anime_ranking(2,200)
  WHERE saga_id='fixture-ranking-1c8a00';
  IF v_row.saga_id IS NULL OR v_row.votes <> 2 OR v_row.score < 80 OR v_row.score > 90 THEN
    RAISE EXCEPTION 'global ranking omitted or corrupted eligible fixture ratings';
  END IF;
  SELECT * INTO v_row FROM public.miranking_public_global_podium(10)
  WHERE username='pr1fx1c8a_author_a';
  IF v_row.opinion_count <> 9 THEN
    RAISE EXCEPTION 'podium did not count only the 9 approved fixture reviews';
  END IF;
  IF EXISTS (SELECT 1 FROM public.miranking_public_global_podium(10)
      WHERE username='pr1fx1c8a_author_a' AND opinion_count > 9) THEN
    RAISE EXCEPTION 'podium counted pending or rejected reviews';
  END IF;

  SELECT * INTO v_row FROM public.miranking_set_public_list_like(
    'f1240000-0000-4000-8000-000000000201'::uuid,true
  );
  IF NOT v_row.liked OR v_row.likes_count <> 2 THEN RAISE EXCEPTION 'public-list like was not counted'; END IF;
  SELECT * INTO v_row FROM public.miranking_set_public_list_like(
    'f1240000-0000-4000-8000-000000000201'::uuid,false
  );
  IF v_row.liked OR v_row.likes_count <> 1 THEN RAISE EXCEPTION 'public-list unlike was not counted'; END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000001',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000001","role":"authenticated"}',true);
  SELECT count(*) INTO v_count FROM public.miranking_get_shared_list('pr1-list-private-token-20261217-1');
  IF v_count <> 1 THEN RAISE EXCEPTION 'owner cannot read their own private list by token'; END IF;
  BEGIN
    PERFORM 1 FROM public.miranking_set_public_list_like('f1240000-0000-4000-8000-000000000201'::uuid,true);
    RAISE EXCEPTION 'owner unexpectedly liked their own list';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','f1240000-0000-4000-8000-000000000003',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{"sub":"f1240000-0000-4000-8000-000000000003","role":"authenticated"}',true);
  PERFORM public.miranking_block_user('f1240000-0000-4000-8000-000000000002'::uuid);
  IF NOT EXISTS (SELECT 1 FROM public.miranking_get_my_blocks()
      WHERE blocked_id='f1240000-0000-4000-8000-000000000002'::uuid) THEN
    RAISE EXCEPTION 'block RPC did not record the caller block';
  END IF;
  IF EXISTS (SELECT 1 FROM public.friendships WHERE
      requester_id IN ('f1240000-0000-4000-8000-000000000002'::uuid,'f1240000-0000-4000-8000-000000000003'::uuid)
      AND receiver_id IN ('f1240000-0000-4000-8000-000000000002'::uuid,'f1240000-0000-4000-8000-000000000003'::uuid)) THEN
    RAISE EXCEPTION 'block RPC did not remove the fixture friendship';
  END IF;
  IF EXISTS (SELECT 1 FROM public.social_follows WHERE
      follower_id IN ('f1240000-0000-4000-8000-000000000002'::uuid,'f1240000-0000-4000-8000-000000000003'::uuid)
      AND following_id IN ('f1240000-0000-4000-8000-000000000002'::uuid,'f1240000-0000-4000-8000-000000000003'::uuid)) THEN
    RAISE EXCEPTION 'block RPC did not remove the fixture follows';
  END IF;
  SELECT count(*) INTO v_count FROM public.miranking_public_global_reviews(ARRAY['fixture-ranking-1c8a00'],100);
  IF v_count <> 1 THEN RAISE EXCEPTION 'viewer still sees the blocked author review'; END IF;
  IF EXISTS (SELECT 1 FROM public.miranking_public_global_podium(10)
      WHERE username='pr1fx1c8a_author_b') THEN
    RAISE EXCEPTION 'podium still includes the viewer-blocked author';
  END IF;
  PERFORM public.miranking_unblock_user('f1240000-0000-4000-8000-000000000002'::uuid);
  IF EXISTS (SELECT 1 FROM public.miranking_get_my_blocks()
      WHERE blocked_id='f1240000-0000-4000-8000-000000000002'::uuid) THEN
    RAISE EXCEPTION 'unblock RPC left the fixture block in place';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.miranking_public_global_podium(10)
      WHERE username='pr1fx1c8a_author_b' AND opinion_count=2) THEN
    RAISE EXCEPTION 'unblocked approved reviews did not return to Podium';
  END IF;
END
$authenticated_checks$;

ROLLBACK;
