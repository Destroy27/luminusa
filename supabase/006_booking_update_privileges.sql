-- PostgREST requires table-level UPDATE for booking status changes.
-- The trigger allows authenticated users to change status only.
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

grant update on table public.bookings to authenticated;
