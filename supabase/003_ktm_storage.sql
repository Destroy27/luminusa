-- Luminusa: kolom KTM + bucket storage verifikasi (Slice A - T08/T09).
-- Jalankan di Supabase Dashboard > SQL Editor.

alter table public.profiles
  add column if not exists ktm_url text;

comment on column public.profiles.ktm_url is 'URL publik foto KTM pengajar untuk verifikasi.';

-- Bucket untuk dokumen verifikasi (KTM).
insert into storage.buckets (id, name, public)
values ('verification-docs', 'verification-docs', true)
on conflict (id) do nothing;

-- Policy storage: user login boleh upload/update file di folder miliknya sendiri.
drop policy if exists "verification_docs_insert_own" on storage.objects;
create policy "verification_docs_insert_own" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'verification-docs'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "verification_docs_update_own" on storage.objects;
create policy "verification_docs_update_own" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'verification-docs'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "verification_docs_select" on storage.objects;
create policy "verification_docs_select" on storage.objects
  for select to authenticated
  using (bucket_id = 'verification-docs');

drop policy if exists "verification_docs_delete_own" on storage.objects;
create policy "verification_docs_delete_own" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'verification-docs'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
    )
  );
