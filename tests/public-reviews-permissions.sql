-- Read-only role, RLS and function ACL assertions for an isolated database after applying
-- MiRanking_1.124_public_reviews.sql. This script writes no rows or schema objects.
BEGIN;

DO $checks$
DECLARE
  v_reader oid := 'miranking_public_reviews_reader'::regrole;
  v_reactor oid := 'miranking_review_reactor'::regrole;
  v_blocker oid := 'miranking_block_manager'::regrole;
  v_lists_reader oid := 'miranking_public_lists_reader'::regrole;
  v_list_reactor oid := 'miranking_list_reactor'::regrole;
  v_fn oid;
BEGIN
  IF (SELECT rolcanlogin OR rolsuper OR rolbypassrls OR rolcreaterole
      FROM pg_catalog.pg_roles WHERE oid=v_reader) THEN
    RAISE EXCEPTION 'reader role has excessive role attributes';
  END IF;
  IF (SELECT rolcanlogin OR rolsuper OR rolbypassrls OR rolcreaterole
      FROM pg_catalog.pg_roles WHERE oid=v_reactor) THEN
    RAISE EXCEPTION 'reactor role has excessive role attributes';
  END IF;
  IF (SELECT rolcanlogin OR rolsuper OR rolbypassrls OR rolcreaterole
      FROM pg_catalog.pg_roles WHERE oid=v_blocker) THEN
    RAISE EXCEPTION 'block manager role has excessive role attributes';
  END IF;
  IF (SELECT rolcanlogin OR rolsuper OR rolbypassrls OR rolcreaterole
      FROM pg_catalog.pg_roles WHERE oid=v_lists_reader) THEN
    RAISE EXCEPTION 'public list reader role has excessive role attributes';
  END IF;
  IF (SELECT rolcanlogin OR rolsuper OR rolbypassrls OR rolcreaterole
      FROM pg_catalog.pg_roles WHERE oid=v_list_reactor) THEN
    RAISE EXCEPTION 'list reactor role has excessive role attributes';
  END IF;

  IF has_schema_privilege(v_reader,'public','CREATE')
     OR has_schema_privilege(v_reactor,'public','CREATE')
     OR has_schema_privilege(v_blocker,'public','CREATE')
     OR has_schema_privilege(v_lists_reader,'public','CREATE')
     OR has_schema_privilege(v_list_reactor,'public','CREATE') THEN
    RAISE EXCEPTION 'dedicated RPC role retains CREATE on public';
  END IF;
  IF has_table_privilege('anon','public.social_reviews','SELECT')
     OR has_table_privilege('anon','public.profiles','SELECT')
     OR has_table_privilege('anon','public.social_review_likes','SELECT')
     OR has_table_privilege('anon','public.social_review_dislikes','SELECT')
     OR has_table_privilege('anon','public.social_review_replies','SELECT')
     OR has_table_privilege('anon','public.social_user_roles','SELECT')
     OR has_table_privilege('anon','public.social_blocks','SELECT')
     OR has_table_privilege('anon','public.social_scores','SELECT')
     OR has_table_privilege('anon','public.friendships','SELECT')
     OR has_table_privilege('anon','public.social_follows','SELECT')
     OR has_table_privilege('anon','public.social_list_likes','SELECT') THEN
    RAISE EXCEPTION 'anon has direct SELECT on a protected base table';
  END IF;
  IF has_table_privilege('anon','public.social_reviews','TRUNCATE')
     OR has_table_privilege('anon','public.profiles','TRUNCATE')
     OR has_table_privilege('anon','public.social_scores','TRUNCATE')
     OR has_table_privilege('anon','public.social_review_likes','TRUNCATE')
     OR has_table_privilege('anon','public.social_review_dislikes','TRUNCATE')
     OR has_table_privilege('anon','public.social_review_replies','TRUNCATE')
     OR has_table_privilege('anon','public.social_user_roles','TRUNCATE')
     OR has_table_privilege('anon','public.social_blocks','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_reviews','TRUNCATE')
     OR has_table_privilege('authenticated','public.profiles','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_scores','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_review_likes','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_review_dislikes','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_review_replies','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_user_roles','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_blocks','TRUNCATE')
     OR has_table_privilege('anon','public.friendships','TRUNCATE')
     OR has_table_privilege('anon','public.social_follows','TRUNCATE')
     OR has_table_privilege('authenticated','public.friendships','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_follows','TRUNCATE')
     OR has_table_privilege('anon','public.social_lists','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_lists','TRUNCATE')
     OR has_table_privilege('anon','public.social_list_likes','TRUNCATE')
     OR has_table_privilege('authenticated','public.social_list_likes','TRUNCATE') THEN
    RAISE EXCEPTION 'application roles retain a table-wide TRUNCATE privilege';
  END IF;
  IF NOT has_table_privilege('anon','public.social_lists','SELECT') THEN
    RAISE EXCEPTION 'public list table read grant was removed unexpectedly';
  END IF;
  IF has_table_privilege('anon','public.profiles','INSERT')
     OR has_table_privilege('anon','public.profiles','UPDATE')
     OR has_table_privilege('anon','public.profiles','DELETE')
     OR has_table_privilege('anon','public.social_reviews','INSERT')
     OR has_table_privilege('anon','public.social_reviews','UPDATE')
     OR has_table_privilege('anon','public.social_reviews','DELETE') THEN
    RAISE EXCEPTION 'anon retains direct write privileges on social data';
  END IF;
  IF NOT has_function_privilege('anon','public.miranking_global_anime_ranking(integer,integer)','EXECUTE')
     OR NOT has_function_privilege('anon','public.miranking_public_global_reviews(text[],integer)','EXECUTE')
     OR NOT has_function_privilege('anon','public.miranking_public_global_podium(integer)','EXECUTE')
     OR NOT has_function_privilege('anon','public.miranking_global_public_lists(text,integer)','EXECUTE')
     OR NOT has_function_privilege('anon','public.miranking_get_shared_list(text)','EXECUTE') THEN
    RAISE EXCEPTION 'anon is missing a public read RPC grant';
  END IF;
  IF has_function_privilege('anon','public.miranking_toggle_global_review_reaction(uuid,text)','EXECUTE')
     OR has_function_privilege('anon','public.miranking_get_my_blocks()','EXECUTE')
     OR has_function_privilege('anon','public.miranking_block_user(uuid)','EXECUTE')
     OR has_function_privilege('anon','public.miranking_unblock_user(uuid)','EXECUTE')
     OR has_function_privilege('anon','public.miranking_set_public_list_like(uuid,boolean)','EXECUTE') THEN
    RAISE EXCEPTION 'anon can execute a mutation or block RPC';
  END IF;
  IF NOT has_function_privilege('authenticated','public.miranking_toggle_global_review_reaction(uuid,text)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.miranking_get_my_blocks()','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.miranking_block_user(uuid)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.miranking_unblock_user(uuid)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.miranking_set_public_list_like(uuid,boolean)','EXECUTE')
     OR NOT has_function_privilege('authenticated','public.miranking_get_shared_list(text)','EXECUTE') THEN
    RAISE EXCEPTION 'authenticated lost an existing social mutation RPC';
  END IF;

  IF has_table_privilege(v_reader,'public.social_reviews','INSERT')
     OR has_table_privilege(v_reader,'public.social_reviews','UPDATE')
     OR has_table_privilege(v_reader,'public.social_reviews','DELETE')
     OR has_table_privilege(v_reader,'public.profiles','UPDATE') THEN
    RAISE EXCEPTION 'reader role has write privileges';
  END IF;
  IF has_column_privilege(v_reader,'public.profiles','bio','SELECT')
     OR has_column_privilege(v_reader,'public.profiles','hidden_gems','SELECT')
     OR has_column_privilege(v_reader,'public.profiles','last_viewed_at','SELECT')
     OR has_column_privilege(v_reader,'public.profiles','terms_accepted_at','SELECT') THEN
    RAISE EXCEPTION 'reader role can access private profile columns';
  END IF;
  IF has_table_privilege(v_lists_reader,'public.social_reviews','SELECT')
     OR has_table_privilege(v_list_reactor,'public.social_reviews','SELECT')
     OR has_table_privilege(v_lists_reader,'public.social_list_likes','INSERT')
     OR has_table_privilege(v_list_reactor,'public.social_list_likes','TRUNCATE')
     OR has_table_privilege(v_list_reactor,'public.profiles','SELECT')
     OR has_table_privilege(v_list_reactor,'public.social_reviews','SELECT')
     OR has_table_privilege(v_list_reactor,'public.profiles','SELECT')
     OR has_table_privilege(v_blocker,'public.profiles','SELECT')
     OR has_table_privilege(v_blocker,'public.social_reviews','SELECT')
     OR has_table_privilege(v_blocker,'public.social_scores','SELECT')
     OR has_table_privilege(v_blocker,'public.friendships','INSERT')
     OR has_table_privilege(v_blocker,'public.social_follows','INSERT')
     OR has_table_privilege(v_reactor,'public.profiles','SELECT')
     OR has_table_privilege(v_reactor,'public.social_reviews','UPDATE')
     OR has_table_privilege(v_reactor,'public.social_reviews','DELETE') THEN
    RAISE EXCEPTION 'reactor role has access outside reaction writes';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_class c
    JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='public'
      AND c.relname IN ('social_reviews','profiles','social_scores','social_review_likes','social_review_dislikes','social_review_replies','social_user_roles','social_blocks','friendships','social_follows','social_lists','social_list_likes')
      AND NOT c.relrowsecurity
  ) THEN RAISE EXCEPTION 'RLS is disabled on a protected social table'; END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_policies
    WHERE schemaname='public' AND tablename='social_reviews'
      AND policyname='social_reviews_public_read'
      AND roles @> ARRAY['authenticated']::name[]
      AND qual LIKE '%approved%'
  ) THEN RAISE EXCEPTION 'approved-only authenticated policy is missing'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_policies
    WHERE schemaname='public' AND tablename='social_reviews'
      AND policyname='social_reviews_select_own'
      AND qual LIKE '%auth.uid%'
  ) THEN RAISE EXCEPTION 'owner SELECT policy for private statuses is missing'; END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_policies
    WHERE schemaname='public' AND tablename='profiles'
      AND policyname='miranking_public_reviews_reader_profiles'
      AND qual LIKE '%social_scores%'
  ) THEN RAISE EXCEPTION 'eligible ranking profiles are hidden from the reader RPC role'; END IF;

  FOREACH v_fn IN ARRAY ARRAY[
    'public.miranking_global_anime_ranking(integer,integer)'::regprocedure::oid,
    'public.miranking_public_global_reviews(text[],integer)'::regprocedure::oid,
    'public.miranking_public_global_podium(integer)'::regprocedure::oid,
    'public.miranking_toggle_global_review_reaction(uuid,text)'::regprocedure::oid,
    'public.miranking_get_my_blocks()'::regprocedure::oid,
    'public.miranking_block_user(uuid)'::regprocedure::oid,
    'public.miranking_unblock_user(uuid)'::regprocedure::oid,
    'public.miranking_global_public_lists(text,integer)'::regprocedure::oid,
    'public.miranking_get_shared_list(text)'::regprocedure::oid,
    'public.miranking_set_public_list_like(uuid,boolean)'::regprocedure::oid
  ] LOOP
    IF NOT (SELECT prosecdef FROM pg_catalog.pg_proc WHERE oid=v_fn) THEN
      RAISE EXCEPTION 'RPC is not SECURITY DEFINER: %', v_fn::regprocedure;
    END IF;
    IF NOT EXISTS (
      SELECT 1 FROM pg_catalog.pg_proc p
      WHERE p.oid=v_fn AND p.proconfig @> ARRAY['search_path=""']
    ) THEN RAISE EXCEPTION 'RPC search_path is not empty: %', v_fn::regprocedure; END IF;
    IF EXISTS (
      SELECT 1 FROM pg_catalog.pg_proc p
      CROSS JOIN LATERAL pg_catalog.aclexplode(
        coalesce(p.proacl, pg_catalog.acldefault('f',p.proowner))
      ) AS acl
      WHERE p.oid=v_fn AND acl.grantee=0 AND acl.privilege_type='EXECUTE'
    ) THEN RAISE EXCEPTION 'RPC still has PUBLIC EXECUTE: %', v_fn::regprocedure; END IF;
  END LOOP;

  IF EXISTS (SELECT 1 FROM pg_catalog.pg_auth_members WHERE roleid IN (v_reader,v_reactor,v_blocker,v_lists_reader,v_list_reactor) OR member IN (v_reader,v_reactor,v_blocker,v_lists_reader,v_list_reactor)) THEN
    RAISE EXCEPTION 'dedicated RPC roles have role memberships';
  END IF;

  IF pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_global_anime_ranking(integer,integer)'::regprocedure))
       <> 'miranking_public_reviews_reader'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_public_global_reviews(text[],integer)'::regprocedure))
       <> 'miranking_public_reviews_reader'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_public_global_podium(integer)'::regprocedure))
       <> 'miranking_public_reviews_reader'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_toggle_global_review_reaction(uuid,text)'::regprocedure))
       <> 'miranking_review_reactor'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_get_my_blocks()'::regprocedure))
       <> 'miranking_block_manager'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_block_user(uuid)'::regprocedure))
       <> 'miranking_block_manager'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_unblock_user(uuid)'::regprocedure))
       <> 'miranking_block_manager'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_get_shared_list(text)'::regprocedure))
       <> 'miranking_public_lists_reader'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_global_public_lists(text,integer)'::regprocedure))
       <> 'miranking_public_lists_reader'
     OR pg_get_userbyid((SELECT proowner FROM pg_catalog.pg_proc WHERE oid='public.miranking_set_public_list_like(uuid,boolean)'::regprocedure))
       <> 'miranking_list_reactor' THEN
    RAISE EXCEPTION 'RPC owner does not match its least-privilege role';
  END IF;
END
$checks$;

ROLLBACK;
