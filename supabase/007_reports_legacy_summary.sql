-- Older schemas required summary, while current reports use material.
do $$
begin
  if to_regclass('public.reports') is null then
    raise exception 'Tabel public.reports belum tersedia; jalankan skrip inti terlebih dahulu.';
  end if;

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
