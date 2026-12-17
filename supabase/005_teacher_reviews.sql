-- T014: expose only non-identifying review fields on teacher detail pages.
-- Run after 004_core_tables.sql in Supabase SQL Editor.

create or replace view public.teacher_reviews
with (security_barrier = true, security_invoker = false)
as
  select teacher_id, rating, comment, created_at
  from public.reviews;

revoke all on public.teacher_reviews from anon, authenticated;
grant select on public.teacher_reviews to authenticated;