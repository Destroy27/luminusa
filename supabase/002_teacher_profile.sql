-- Luminusa: kolom profil pengajar (Slice A - T07).
-- Jalankan di Supabase Dashboard > SQL Editor.

alter table public.profiles
  add column if not exists bio text,
  add column if not exists subjects text[] not null default '{}',
  add column if not exists hourly_rate integer,
  add column if not exists location_name text,
  add column if not exists latitude double precision,
  add column if not exists longitude double precision;

comment on column public.profiles.bio is 'Bio singkat pengajar.';
comment on column public.profiles.subjects is 'Daftar mata pelajaran yang diajarkan.';
comment on column public.profiles.hourly_rate is 'Tarif per sesi/jam dalam rupiah.';
comment on column public.profiles.location_name is 'Nama area/lokasi pengajar.';
