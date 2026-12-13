-- Luminusa: tabel profil dan aturan akses dasar.
--
-- Jalankan sekali di Supabase Dashboard > SQL Editor > New query > Run.
-- Aman dijalankan ulang (memakai IF NOT EXISTS dan DROP POLICY IF EXISTS).
-- Tabel lain (pengajar, pesanan, laporan, ulasan, soal) menyusul di T02.

-- 1. Tabel profil, satu baris untuk setiap akun Supabase Auth.
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  role text not null default 'orang_tua'
    check (role in ('orang_tua', 'pengajar', 'admin')),
  phone text,
  photo_url text,
  is_verified boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is
  'Profil pengguna Luminusa: orang tua, pengajar, atau admin.';

-- 2. Kolom updated_at ikut berubah setiap ada perubahan baris.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- 3. Profil dibuat otomatis saat akun baru mendaftar.
--    Nilai diambil dari metadata yang dikirim aplikasi (full_name, role).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    case
      when new.raw_user_meta_data ->> 'role' in ('orang_tua', 'pengajar')
        then new.raw_user_meta_data ->> 'role'
      else 'orang_tua'
    end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 4. Penanda admin, dipakai aturan akses di bawah.
--    SECURITY DEFINER supaya tidak terjadi rekursi saat membaca tabel sendiri.
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- 5. Aktifkan RLS: setiap orang hanya melihat barisnya sendiri, admin melihat semua.
alter table public.profiles enable row level security;

drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated
  using (auth.uid() = id or public.is_admin());

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated
  with check (auth.uid() = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (auth.uid() = id or public.is_admin())
  with check (auth.uid() = id or public.is_admin());

-- 6. Hak akses tabel untuk pengguna yang sudah login. Anon tidak diberi akses.
grant select, insert, update on public.profiles to authenticated;

-- 7. Cek hasil: harus muncul 1 baris tabel profiles.
select table_name
from information_schema.tables
where table_schema = 'public' and table_name = 'profiles';
