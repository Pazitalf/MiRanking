-- Run in the Supabase SQL Editor after the existing social_lists migration.
-- This adds likes for public lists and safe RPCs for the Global list browser.

create table if not exists public.social_list_likes (
  list_id uuid not null references public.social_lists(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (list_id, user_id)
);

create index if not exists social_list_likes_list_id_idx
  on public.social_list_likes (list_id);

alter table public.social_list_likes enable row level security;
revoke all on table public.social_list_likes from anon, authenticated;

create or replace function public.miranking_global_public_lists(
  p_sort text default 'likes',
  p_limit integer default 80
)
returns table (
  id uuid,
  token text,
  user_id uuid,
  title text,
  description text,
  visibility text,
  items jsonb,
  created_at timestamptz,
  updated_at timestamptz,
  likes_count bigint,
  liked_by_me boolean,
  username text,
  display_name text,
  avatar text
)
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select
    l.id,
    l.token,
    l.user_id,
    l.title,
    l.description,
    l.visibility,
    coalesce(l.items::jsonb, '[]'::jsonb),
    l.created_at,
    l.updated_at,
    count(lk.user_id)::bigint,
    coalesce(bool_or(lk.user_id = auth.uid()), false),
    p.username,
    p.display_name,
    p.avatar
  from public.social_lists as l
  left join public.social_list_likes as lk on lk.list_id = l.id
  left join public.profiles as p on p.id = l.user_id
  where l.visibility = 'public'
  group by l.id, p.id
  order by
    case when lower(coalesce(p_sort, 'likes')) = 'likes' then count(lk.user_id) end desc nulls last,
    l.created_at desc
  limit greatest(1, least(coalesce(p_limit, 80), 100));
$$;

create or replace function public.miranking_set_public_list_like(
  p_list_id uuid,
  p_liked boolean
)
returns table (liked boolean, likes_count bigint)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  list_owner uuid;
begin
  if auth.uid() is null then
    raise exception 'Sign in to like a list.';
  end if;

  select l.user_id
    into list_owner
    from public.social_lists as l
   where l.id = p_list_id
     and l.visibility = 'public';

  if list_owner is null then
    raise exception 'Public list not found.';
  end if;

  if list_owner = auth.uid() then
    raise exception 'You cannot like your own list.';
  end if;

  if coalesce(p_liked, false) then
    insert into public.social_list_likes (list_id, user_id)
    values (p_list_id, auth.uid())
    on conflict (list_id, user_id) do nothing;
  else
    delete from public.social_list_likes
     where list_id = p_list_id
       and user_id = auth.uid();
  end if;

  return query
    select
      exists (
        select 1 from public.social_list_likes as lk
         where lk.list_id = p_list_id and lk.user_id = auth.uid()
      ),
      (select count(*)::bigint from public.social_list_likes as lk where lk.list_id = p_list_id);
end;
$$;

revoke all on function public.miranking_global_public_lists(text, integer) from public;
revoke all on function public.miranking_set_public_list_like(uuid, boolean) from public;
grant execute on function public.miranking_global_public_lists(text, integer) to anon, authenticated;
grant execute on function public.miranking_set_public_list_like(uuid, boolean) to authenticated;
