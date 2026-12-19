-- Admin user listing and account status management (T09).
-- Run after 001_profiles.sql and 004_core_tables.sql.
begin;

alter table public.profiles
  add column if not exists account_status text not null default 'aktif',
  add column if not exists status_reason text,
  add column if not exists status_changed_at timestamptz;

update public.profiles
set account_status = 'aktif'
where account_status is null;

alter table public.profiles
  alter column account_status set default 'aktif',
  alter column account_status set not null;

do $$
begin
  if exists (
    select 1
    from public.profiles
    where account_status is null
       or account_status not in ('aktif', 'suspend', 'blacklist')
  ) then
    raise exception
      'Admin migration stopped: profiles.account_status contains an unsupported value.';
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and conname = 'profiles_account_status_check'
  ) then
    alter table public.profiles
      add constraint profiles_account_status_check
      check (account_status in ('aktif', 'suspend', 'blacklist'));
  end if;
end
$$;

comment on column public.profiles.account_status is
  'Status akun yang dikelola admin: aktif, suspend, atau blacklist.';
comment on column public.profiles.status_reason is
  'Alasan perubahan status akun terakhir oleh admin.';
comment on column public.profiles.status_changed_at is
  'Waktu perubahan status akun terakhir oleh admin.';

create or replace function public.admin_list_users()
returns table (
  id uuid,
  email text,
  full_name text,
  role text,
  phone text,
  photo_url text,
  is_verified boolean,
  account_status text,
  status_reason text,
  status_changed_at timestamptz,
  joined_at timestamptz,
  total_bookings_as_parent bigint,
  total_bookings_as_teacher bigint,
  completed_bookings_as_teacher bigint,
  avg_rating_as_teacher numeric,
  review_count_as_teacher bigint,
  review_count_given_as_parent bigint
)
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
begin
  if not coalesce(public.is_admin(), false) then
    raise exception 'Hanya admin yang boleh melihat daftar pengguna.'
      using errcode = '42501';
  end if;

  return query
  with parent_bookings as (
    select booking.parent_id, count(*)::bigint as booking_count
    from public.bookings as booking
    group by booking.parent_id
  ),
  teacher_bookings as (
    select
      booking.teacher_id,
      count(*)::bigint as booking_count,
      count(*) filter (where booking.status = 'selesai')
        as completed_booking_count
    from public.bookings as booking
    group by booking.teacher_id
  ),
  teacher_reviews as (
    select
      review.teacher_id,
      avg(review.rating)::numeric as average_rating,
      count(*)::bigint as review_count
    from public.reviews as review
    group by review.teacher_id
  ),
  parent_reviews as (
    select review.parent_id, count(*)::bigint as review_count
    from public.reviews as review
    group by review.parent_id
  )
  select
    profile.id,
    profile.email,
    profile.full_name,
    profile.role,
    profile.phone,
    profile.photo_url,
    profile.is_verified,
    profile.account_status,
    profile.status_reason,
    profile.status_changed_at,
    profile.created_at as joined_at,
    coalesce(parent_booking.booking_count, 0)::bigint,
    coalesce(teacher_booking.booking_count, 0)::bigint,
    coalesce(teacher_booking.completed_booking_count, 0)::bigint,
    teacher_review.average_rating,
    coalesce(teacher_review.review_count, 0)::bigint,
    coalesce(parent_review.review_count, 0)::bigint
  from public.profiles as profile
  left join parent_bookings as parent_booking
    on parent_booking.parent_id = profile.id
  left join teacher_bookings as teacher_booking
    on teacher_booking.teacher_id = profile.id
  left join teacher_reviews as teacher_review
    on teacher_review.teacher_id = profile.id
  left join parent_reviews as parent_review
    on parent_review.parent_id = profile.id
  order by profile.created_at desc, profile.id;
end
$$;

create or replace function public.admin_set_user_status(
  target_user_id uuid,
  new_status text,
  reason text default null
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, pg_temp
as $$
declare
  target_role text;
begin
  if not coalesce(public.is_admin(), false) then
    raise exception 'Hanya admin yang boleh mengubah status akun.'
      using errcode = '42501';
  end if;

  if target_user_id is null then
    raise exception 'Pengguna tujuan tidak valid.'
      using errcode = '22023';
  end if;

  if new_status is null
      or new_status not in ('aktif', 'suspend', 'blacklist') then
    raise exception 'Status akun tidak valid.'
      using errcode = '22023';
  end if;

  if target_user_id = auth.uid() then
    raise exception 'Admin tidak dapat mengubah status akunnya sendiri.'
      using errcode = 'P0001';
  end if;

  select profile.role
    into target_role
  from public.profiles as profile
  where profile.id = target_user_id
  for update;

  if not found then
    raise exception 'Pengguna tidak ditemukan.'
      using errcode = 'P0002';
  end if;

  if target_role = 'admin' then
    raise exception 'Status akun admin tidak dapat diubah dari halaman ini.'
      using errcode = 'P0001';
  end if;

  update public.profiles
  set account_status = new_status,
      status_reason = nullif(btrim(reason), ''),
      status_changed_at = now(),
      updated_at = now()
  where id = target_user_id;
end
$$;

revoke all on function public.admin_list_users() from public, anon;
revoke all on function public.admin_set_user_status(uuid, text, text)
  from public, anon;
grant execute on function public.admin_list_users() to authenticated;
grant execute on function public.admin_set_user_status(uuid, text, text)
  to authenticated;

notify pgrst, 'reload schema';

commit;
