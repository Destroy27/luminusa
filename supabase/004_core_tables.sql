-- Luminusa: tabel inti T02.
-- Jalankan setelah 001_profiles.sql, 002_teacher_profile.sql, dan 003_ktm_storage.sql.
-- Data pengajar tetap berada di profiles agar kompatibel dengan Slice A.

create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_verified_teacher(teacher_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles
    where id = teacher_user_id
      and role = 'pengajar'
      and is_verified
  );
$$;

revoke all on function public.current_user_role() from public;
grant execute on function public.current_user_role() to authenticated;
revoke all on function public.is_verified_teacher(uuid) from public;
grant execute on function public.is_verified_teacher(uuid) to authenticated;

-- Prevent users from promoting their own role or marking themselves verified.
create or replace function public.protect_profile_privileges()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if not public.is_admin() then
    new.role := old.role;
    new.is_verified := old.is_verified;
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_protect_privileges on public.profiles;
create trigger profiles_protect_privileges
  before update on public.profiles
  for each row execute function public.protect_profile_privileges();

-- A deliberately limited view keeps private profile fields out of teacher search.
create or replace view public.verified_teachers
with (security_barrier = true)
as
  select
    id,
    full_name,
    photo_url,
    bio,
    subjects,
    hourly_rate,
    location_name,
    latitude,
    longitude
  from public.profiles
  where role = 'pengajar' and is_verified;

revoke all on public.verified_teachers from anon, authenticated;
grant select on public.verified_teachers to authenticated;

create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.profiles (id) on delete cascade,
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  subject text not null,
  scheduled_at timestamptz not null,
  end_at timestamptz not null,
  notes text,
  status text not null default 'menunggu'
    check (status in ('menunggu', 'diterima', 'ditolak', 'selesai', 'batal')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint bookings_distinct_participants check (parent_id <> teacher_id),
  constraint bookings_valid_time_range check (end_at > scheduled_at),
  constraint bookings_id_participants_unique unique (id, parent_id, teacher_id)
);

-- Penyelarasan idempoten untuk database lama yang dibuat sebelum kolom end_at ada.
alter table public.bookings
  add column if not exists end_at timestamptz;
update public.bookings
  set end_at = scheduled_at + interval '60 minutes'
  where end_at is null;
alter table public.bookings
  alter column end_at set not null;
do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'bookings_valid_time_range'
      and conrelid = 'public.bookings'::regclass
  ) then
    alter table public.bookings
      add constraint bookings_valid_time_range check (end_at > scheduled_at);
  end if;
end $$;

create index if not exists bookings_parent_schedule_idx
  on public.bookings (parent_id, scheduled_at desc);
create index if not exists bookings_teacher_schedule_idx
  on public.bookings (teacher_id, scheduled_at desc);

create table if not exists public.teacher_availabilities (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  day_of_week smallint not null check (day_of_week between 0 and 6),
  start_time time not null,
  end_time time not null,
  is_available boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint teacher_availabilities_valid_time check (start_time < end_time),
  constraint teacher_availabilities_unique_slot
    unique (teacher_id, day_of_week, start_time, end_time)
);

create index if not exists teacher_availabilities_day_idx
  on public.teacher_availabilities (day_of_week, start_time)
  where is_available;

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique,
  parent_id uuid not null,
  teacher_id uuid not null,
  material text not null,
  understanding_level smallint not null check (understanding_level between 1 and 5),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reports_booking_participants_fk
    foreign key (booking_id, parent_id, teacher_id)
    references public.bookings (id, parent_id, teacher_id)
    on delete cascade
);

-- Compatible with databases that still have the legacy required summary column.
do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'reports'
      and column_name = 'summary'
      and is_nullable = 'NO'
  ) then
    alter table public.reports alter column summary drop not null;
  end if;
end $$;

create index if not exists reports_parent_created_idx
  on public.reports (parent_id, created_at desc);

create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique,
  parent_id uuid not null,
  teacher_id uuid not null,
  rating smallint not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz not null default now(),
  constraint reviews_booking_participants_fk
    foreign key (booking_id, parent_id, teacher_id)
    references public.bookings (id, parent_id, teacher_id)
    on delete cascade
);

create index if not exists reviews_teacher_created_idx
  on public.reviews (teacher_id, created_at desc);

create table if not exists public.questions (
  id bigint generated by default as identity primary key,
  subject text not null,
  grade_level smallint not null check (grade_level between 1 and 6),
  prompt text not null,
  options jsonb not null,
  correct_option_index smallint not null,
  explanation text,
  is_published boolean not null default false,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  constraint questions_options_array check (
    case
      when jsonb_typeof(options) = 'array' then jsonb_array_length(options) >= 2
      else false
    end
  ),
  constraint questions_correct_option_in_range check (
    case
      when jsonb_typeof(options) = 'array'
        then correct_option_index >= 0
          and correct_option_index < jsonb_array_length(options)
      else false
    end
  )
);

create or replace function public.guard_booking_status()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('postgres', 'service_role', 'supabase_admin')
      or coalesce(auth.role(), '') = 'service_role'
      or public.is_admin() then
    return new;
  end if;

  if (new.id, new.parent_id, new.teacher_id, new.subject, new.scheduled_at,
      new.end_at, new.notes, new.created_at, new.updated_at)
     is distinct from
     (old.id, old.parent_id, old.teacher_id, old.subject, old.scheduled_at,
      old.end_at, old.notes, old.created_at, old.updated_at) then
    raise exception 'Kolom pesanan selain status tidak dapat diubah.';
  end if;

  if new.status = old.status then
    return new;
  end if;

  if old.parent_id = auth.uid()
      and public.current_user_role() = 'orang_tua'
      and old.status in ('menunggu', 'diterima')
      and new.status = 'batal' then
    return new;
  end if;

  if old.teacher_id = auth.uid()
      and public.current_user_role() = 'pengajar'
      and (
        (old.status = 'menunggu' and new.status in ('diterima', 'ditolak'))
        or (old.status = 'diterima' and new.status = 'selesai')
      ) then
    return new;
  end if;

  raise exception 'Perubahan status pesanan tidak diizinkan.';
end;
$$;

drop trigger if exists bookings_guard_status on public.bookings;
create trigger bookings_guard_status
  before update on public.bookings
  for each row execute function public.guard_booking_status();

drop trigger if exists bookings_set_updated_at on public.bookings;
create trigger bookings_set_updated_at
  before update on public.bookings
  for each row execute function public.set_updated_at();

drop trigger if exists teacher_availabilities_set_updated_at on public.teacher_availabilities;
create trigger teacher_availabilities_set_updated_at
  before update on public.teacher_availabilities
  for each row execute function public.set_updated_at();

drop trigger if exists reports_set_updated_at on public.reports;
create trigger reports_set_updated_at
  before update on public.reports
  for each row execute function public.set_updated_at();

alter table public.bookings enable row level security;
alter table public.teacher_availabilities enable row level security;
alter table public.reports enable row level security;
alter table public.reviews enable row level security;
alter table public.questions enable row level security;

drop policy if exists bookings_select_participants on public.bookings;
create policy bookings_select_participants on public.bookings
  for select to authenticated
  using (parent_id = auth.uid() or teacher_id = auth.uid() or public.is_admin());

drop policy if exists bookings_insert_parent on public.bookings;
create policy bookings_insert_parent on public.bookings
  for insert to authenticated
  with check (
    parent_id = auth.uid()
    and public.current_user_role() = 'orang_tua'
    and public.is_verified_teacher(teacher_id)
  );

drop policy if exists bookings_update_participants on public.bookings;
create policy bookings_update_participants on public.bookings
  for update to authenticated
  using (
    (parent_id = auth.uid() and public.current_user_role() = 'orang_tua')
    or (teacher_id = auth.uid() and public.current_user_role() = 'pengajar')
    or public.is_admin()
  )
  with check (
    (parent_id = auth.uid() and public.current_user_role() = 'orang_tua')
    or (teacher_id = auth.uid() and public.current_user_role() = 'pengajar')
    or public.is_admin()
  );

drop policy if exists teacher_availabilities_select on public.teacher_availabilities;
create policy teacher_availabilities_select on public.teacher_availabilities
  for select to authenticated
  using (
    teacher_id = auth.uid()
    or public.is_admin()
    or public.is_verified_teacher(teacher_id)
  );

drop policy if exists teacher_availabilities_insert_own on public.teacher_availabilities;
create policy teacher_availabilities_insert_own on public.teacher_availabilities
  for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and public.current_user_role() = 'pengajar'
  );

drop policy if exists teacher_availabilities_update_own on public.teacher_availabilities;
create policy teacher_availabilities_update_own on public.teacher_availabilities
  for update to authenticated
  using (teacher_id = auth.uid() and public.current_user_role() = 'pengajar')
  with check (teacher_id = auth.uid() and public.current_user_role() = 'pengajar');

drop policy if exists teacher_availabilities_delete_own on public.teacher_availabilities;
create policy teacher_availabilities_delete_own on public.teacher_availabilities
  for delete to authenticated
  using (teacher_id = auth.uid() and public.current_user_role() = 'pengajar');

drop policy if exists reports_select_participants on public.reports;
create policy reports_select_participants on public.reports
  for select to authenticated
  using (parent_id = auth.uid() or teacher_id = auth.uid() or public.is_admin());

drop policy if exists reports_insert_teacher on public.reports;
create policy reports_insert_teacher on public.reports
  for insert to authenticated
  with check (
    teacher_id = auth.uid()
    and public.current_user_role() = 'pengajar'
    and exists (
      select 1
      from public.bookings
      where id = booking_id
        and teacher_id = auth.uid()
        and status = 'selesai'
    )
  );

drop policy if exists reports_update_teacher on public.reports;
create policy reports_update_teacher on public.reports
  for update to authenticated
  using (teacher_id = auth.uid() and public.current_user_role() = 'pengajar')
  with check (teacher_id = auth.uid() and public.current_user_role() = 'pengajar');

drop policy if exists reports_delete_admin on public.reports;
create policy reports_delete_admin on public.reports
  for delete to authenticated
  using (public.is_admin());

drop policy if exists reviews_select_participants on public.reviews;
create policy reviews_select_participants on public.reviews
  for select to authenticated
  using (parent_id = auth.uid() or teacher_id = auth.uid() or public.is_admin());

drop policy if exists reviews_insert_parent on public.reviews;
create policy reviews_insert_parent on public.reviews
  for insert to authenticated
  with check (
    parent_id = auth.uid()
    and public.current_user_role() = 'orang_tua'
    and exists (
      select 1
      from public.bookings
      where id = booking_id
        and parent_id = auth.uid()
        and status = 'selesai'
    )
  );

drop policy if exists reviews_delete_admin on public.reviews;
create policy reviews_delete_admin on public.reviews
  for delete to authenticated
  using (public.is_admin());

drop policy if exists questions_select_published on public.questions;
create policy questions_select_published on public.questions
  for select to authenticated
  using (is_published or public.is_admin());

drop policy if exists questions_insert_admin on public.questions;
create policy questions_insert_admin on public.questions
  for insert to authenticated
  with check (public.is_admin());

drop policy if exists questions_update_admin on public.questions;
create policy questions_update_admin on public.questions
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists questions_delete_admin on public.questions;
create policy questions_delete_admin on public.questions
  for delete to authenticated
  using (public.is_admin());

revoke all on public.bookings, public.teacher_availabilities, public.reports,
  public.reviews, public.questions from anon, authenticated;
grant select, insert, update on public.bookings to authenticated;
grant select, insert, delete on public.teacher_availabilities to authenticated;
grant update (day_of_week, start_time, end_time, is_available)
  on public.teacher_availabilities to authenticated;
grant select, insert, delete on public.reports to authenticated;
grant update (material, understanding_level, notes) on public.reports to authenticated;
grant select, insert, delete on public.reviews to authenticated;
grant select, insert, update, delete on public.questions to authenticated;

create or replace view public.teacher_rating_summaries
with (security_barrier = true)
as
  select
    teacher_id,
    count(*)::integer as review_count,
    round(avg(rating)::numeric, 2) as average_rating
  from public.reviews
  group by teacher_id;

revoke all on public.teacher_rating_summaries from anon, authenticated;
grant select on public.teacher_rating_summaries to authenticated;