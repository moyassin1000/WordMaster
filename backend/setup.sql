-- Apply only to a NEW dedicated WordMaster Supabase project after review.
begin;
create table if not exists public.wordmaster_progress(
 user_id uuid primary key references auth.users(id) on delete cascade,
 payload jsonb not null default '{}'::jsonb check (jsonb_typeof(payload)='object' and octet_length(payload::text)<=200000)
);
alter table public.wordmaster_progress enable row level security;
revoke all on public.wordmaster_progress from anon;
grant select, insert, update, delete on public.wordmaster_progress to authenticated;
create policy "read own" on public.wordmaster_progress for select to authenticated using ((select auth.uid())=user_id);
create policy "insert own" on public.wordmaster_progress for insert to authenticated with check ((select auth.uid())=user_id);
create policy "update own" on public.wordmaster_progress for update to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy "delete own" on public.wordmaster_progress for delete to authenticated using ((select auth.uid())=user_id);
alter table public.wordmaster_progress add column if not exists revision bigint not null default 0;
create or replace function public.wm_progress_revision() returns trigger language plpgsql
security invoker set search_path='' as $
begin
  new.revision := old.revision + 1;
  return new;
end; $;
drop trigger if exists wm_progress_revision on public.wordmaster_progress;
create trigger wm_progress_revision before update on public.wordmaster_progress
for each row execute function public.wm_progress_revision();
commit;
