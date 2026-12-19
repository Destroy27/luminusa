-- Teacher-authored questions, parent assignments, and server-graded attempts.
-- Run after 008_questions_schema_compatibility.sql.
begin;

alter table public.questions
  add column if not exists teacher_id uuid
    references public.profiles (id) on delete set null;

create index if not exists questions_teacher_id_idx
  on public.questions (teacher_id)
  where teacher_id is not null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.questions'::regclass
      and conname = 'questions_teacher_content_check'
  ) then
    alter table public.questions
      add constraint questions_teacher_content_check
      check (
        teacher_id is null
        or (
          length(btrim(subject)) > 0
          and length(btrim(prompt)) > 0
          and jsonb_typeof(options) = 'array'
          and jsonb_array_length(options) = 4
          and not (options ? '')
        )
      );
  end if;
end
$$;

create table if not exists public.practice_assignments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id) on delete cascade,
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  parent_id uuid not null references public.profiles (id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 120),
  subject text not null,
  grade_level smallint not null check (grade_level between 1 and 6),
  created_at timestamptz not null default now()
);

create index if not exists practice_assignments_teacher_id_idx
  on public.practice_assignments (teacher_id, created_at desc);
create index if not exists practice_assignments_parent_id_idx
  on public.practice_assignments (parent_id, created_at desc);

create table if not exists public.practice_assignment_questions (
  assignment_id uuid not null
    references public.practice_assignments (id) on delete cascade,
  question_id uuid not null
    references public.questions (id) on delete restrict,
  position smallint not null check (position >= 0),
  primary key (assignment_id, question_id),
  unique (assignment_id, position)
);

create table if not exists public.practice_attempts (
  id uuid primary key default gen_random_uuid(),
  assignment_id uuid not null
    references public.practice_assignments (id) on delete cascade,
  parent_id uuid not null references public.profiles (id) on delete cascade,
  score smallint not null check (score >= 0),
  total_questions smallint not null check (total_questions > 0),
  answers jsonb not null,
  submitted_at timestamptz not null default now(),
  check (score <= total_questions),
  check (jsonb_typeof(answers) = 'array')
);

create index if not exists practice_attempts_assignment_id_idx
  on public.practice_attempts (assignment_id, submitted_at desc);
create index if not exists practice_attempts_parent_id_idx
  on public.practice_attempts (parent_id, submitted_at desc);

alter table public.practice_assignments enable row level security;
alter table public.practice_assignment_questions enable row level security;
alter table public.practice_attempts enable row level security;

drop policy if exists questions_select_authenticated on public.questions;
create policy questions_select_authenticated on public.questions
  for select to authenticated
  using (
    public.is_admin()
    or teacher_id = auth.uid()
    or (teacher_id is null and is_published)
  );

drop policy if exists questions_insert_admin on public.questions;
drop policy if exists questions_insert_owner_or_admin on public.questions;
create policy questions_insert_owner_or_admin on public.questions
  for insert to authenticated
  with check (
    public.is_admin()
    or (
      public.user_role() = 'pengajar'
      and teacher_id = auth.uid()
      and not is_published
    )
  );

drop policy if exists questions_update_admin on public.questions;
drop policy if exists questions_update_owner_or_admin on public.questions;
create policy questions_update_owner_or_admin on public.questions
  for update to authenticated
  using (
    public.is_admin()
    or (
      teacher_id = auth.uid()
      and not is_published
      and not exists (
        select 1
        from public.practice_assignment_questions as aq
        where aq.question_id = questions.id
      )
    )
  )
  with check (
    public.is_admin()
    or (
      public.user_role() = 'pengajar'
      and teacher_id = auth.uid()
      and not is_published
    )
  );

drop policy if exists questions_delete_admin on public.questions;
drop policy if exists questions_delete_owner_or_admin on public.questions;
create policy questions_delete_owner_or_admin on public.questions
  for delete to authenticated
  using (
    public.is_admin()
    or (
      teacher_id = auth.uid()
      and not is_published
      and not exists (
        select 1
        from public.practice_assignment_questions as aq
        where aq.question_id = questions.id
      )
    )
  );

drop policy if exists practice_assignments_select_participants
  on public.practice_assignments;
create policy practice_assignments_select_participants
  on public.practice_assignments
  for select to authenticated
  using (
    public.is_admin()
    or teacher_id = auth.uid()
    or parent_id = auth.uid()
  );

drop policy if exists practice_assignment_questions_select_teacher
  on public.practice_assignment_questions;
create policy practice_assignment_questions_select_teacher
  on public.practice_assignment_questions
  for select to authenticated
  using (
    public.is_admin()
    or exists (
      select 1
      from public.practice_assignments as a
      where a.id = assignment_id
        and a.teacher_id = auth.uid()
    )
  );

drop policy if exists practice_attempts_select_participants
  on public.practice_attempts;
create policy practice_attempts_select_participants
  on public.practice_attempts
  for select to authenticated
  using (
    public.is_admin()
    or parent_id = auth.uid()
    or exists (
      select 1
      from public.practice_assignments as a
      where a.id = assignment_id
        and a.teacher_id = auth.uid()
    )
  );

grant select, insert, update, delete on public.questions to authenticated;
grant select on public.practice_assignments to authenticated;
grant select on public.practice_assignment_questions to authenticated;
grant select on public.practice_attempts to authenticated;

create or replace function public.teacher_practice_recipients()
returns table (
  booking_id uuid,
  parent_id uuid,
  parent_name text,
  subject text,
  scheduled_at timestamptz
)
language plpgsql
security definer
stable
set search_path = public
as $$
begin
  if auth.uid() is null or public.user_role() <> 'pengajar' then
    raise exception 'Hanya pengajar yang dapat melihat daftar penerima latihan.'
      using errcode = '42501';
  end if;

  return query
  select b.id, b.parent_id, p.full_name, b.subject, b.scheduled_at
  from public.bookings as b
  join public.profiles as p on p.id = b.parent_id
  where b.teacher_id = auth.uid()
    and b.status = 'selesai'
  order by b.scheduled_at desc;
end;
$$;

create or replace function public.teacher_assigned_question_ids()
returns table (question_id uuid)
language plpgsql
security definer
stable
set search_path = public
as $$
begin
  if auth.uid() is null or public.user_role() <> 'pengajar' then
    raise exception 'Hanya pengajar yang dapat melihat soal yang sudah ditugaskan.'
      using errcode = '42501';
  end if;

  return query
  select distinct aq.question_id
  from public.practice_assignment_questions as aq
  join public.practice_assignments as a on a.id = aq.assignment_id
  where a.teacher_id = auth.uid();
end;
$$;

create or replace function public.create_practice_assignment(
  p_booking_id uuid,
  p_title text,
  p_question_ids uuid[]
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking public.bookings%rowtype;
  v_assignment_id uuid;
  v_question_count integer;
  v_subject_count integer;
  v_grade_count integer;
  v_subject text;
  v_grade_level smallint;
begin
  if auth.uid() is null or public.user_role() <> 'pengajar' then
    raise exception 'Hanya pengajar yang dapat membuat latihan.'
      using errcode = '42501';
  end if;
  if p_title is null or length(btrim(p_title)) not between 1 and 120 then
    raise exception 'Judul latihan harus berisi 1 sampai 120 karakter.'
      using errcode = '22023';
  end if;
  if p_question_ids is null or cardinality(p_question_ids) not between 1 and 20 then
    raise exception 'Pilih 1 sampai 20 soal untuk latihan.'
      using errcode = '22023';
  end if;
  if cardinality(p_question_ids) <> (
    select count(distinct question_id)
    from unnest(p_question_ids) as selected(question_id)
  ) then
    raise exception 'Soal yang sama tidak boleh dipilih lebih dari sekali.'
      using errcode = '22023';
  end if;

  select * into v_booking
  from public.bookings
  where id = p_booking_id
    and teacher_id = auth.uid()
    and status = 'selesai';
  if not found then
    raise exception 'Sesi selesai untuk penerima ini tidak ditemukan.'
      using errcode = '42501';
  end if;

  perform q.id
  from public.questions as q
  where q.id = any(p_question_ids)
    and q.teacher_id = auth.uid()
  order by q.id
  for update;

  select count(*), count(distinct q.subject), count(distinct q.grade_level),
         min(q.subject), min(q.grade_level)
    into v_question_count, v_subject_count, v_grade_count, v_subject,
         v_grade_level
  from unnest(p_question_ids) as selected(question_id)
  join public.questions as q
    on q.id = selected.question_id
   and q.teacher_id = auth.uid()
   and not q.is_published;

  if v_question_count <> cardinality(p_question_ids) then
    raise exception 'Semua soal harus milik Anda dan belum diterbitkan.'
      using errcode = '42501';
  end if;
  if v_subject_count <> 1 or v_grade_count <> 1 then
    raise exception 'Soal dalam satu latihan harus satu mapel dan kelas.'
      using errcode = '22023';
  end if;
  if v_subject <> v_booking.subject then
    raise exception 'Mapel soal harus sama dengan mapel sesi selesai.'
      using errcode = '22023';
  end if;

  insert into public.practice_assignments (
    booking_id, teacher_id, parent_id, title, subject, grade_level
  )
  values (
    v_booking.id, auth.uid(), v_booking.parent_id, btrim(p_title), v_subject,
    v_grade_level
  )
  returning id into v_assignment_id;

  insert into public.practice_assignment_questions (
    assignment_id, question_id, position
  )
  select v_assignment_id, selected.question_id, (selected.ordinality - 1)::smallint
  from unnest(p_question_ids) with ordinality
    as selected(question_id, ordinality);

  return v_assignment_id;
end;
$$;

create or replace function public.get_assigned_practice(p_assignment_id uuid)
returns jsonb
language plpgsql
security definer
stable
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if auth.uid() is null or public.user_role() <> 'orang_tua' then
    raise exception 'Hanya orang tua yang dapat membuka latihan ini.'
      using errcode = '42501';
  end if;

  select jsonb_build_object(
    'id', a.id,
    'title', a.title,
    'subject', a.subject,
    'grade_level', a.grade_level,
    'questions', coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', q.id,
          'prompt', q.prompt,
          'options', q.options
        ) order by aq.position
      ),
      '[]'::jsonb
    )
  )
  into v_result
  from public.practice_assignments as a
  join public.practice_assignment_questions as aq
    on aq.assignment_id = a.id
  join public.questions as q on q.id = aq.question_id
  where a.id = p_assignment_id
    and a.parent_id = auth.uid()
  group by a.id;

  if v_result is null then
    raise exception 'Latihan tidak ditemukan atau bukan milik akun ini.'
      using errcode = '42501';
  end if;
  return v_result;
end;
$$;

create or replace function public.submit_practice_attempt(
  p_assignment_id uuid,
  p_answers jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_expected_count integer;
  v_answer_count integer;
  v_distinct_count integer;
  v_score smallint;
  v_attempt_id uuid;
  v_submitted_at timestamptz;
begin
  if auth.uid() is null or public.user_role() <> 'orang_tua' then
    raise exception 'Hanya orang tua yang dapat mengirim hasil latihan.'
      using errcode = '42501';
  end if;
  if jsonb_typeof(p_answers) <> 'array' then
    raise exception 'Jawaban latihan tidak valid.'
      using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.practice_assignments
    where id = p_assignment_id and parent_id = auth.uid()
  ) then
    raise exception 'Latihan tidak ditemukan atau bukan milik akun ini.'
      using errcode = '42501';
  end if;

  select count(*) into v_expected_count
  from public.practice_assignment_questions
  where assignment_id = p_assignment_id;
  select count(*), count(distinct value ->> 'question_id')
    into v_answer_count, v_distinct_count
  from jsonb_array_elements(p_answers);

  if v_answer_count = 0 or v_answer_count <> v_expected_count
     or v_distinct_count <> v_expected_count then
    raise exception 'Jawaban harus mencakup setiap soal tepat satu kali.'
      using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(p_answers) as answer(value)
    left join public.practice_assignment_questions as aq
      on aq.assignment_id = p_assignment_id
     and aq.question_id = (answer.value ->> 'question_id')::uuid
    left join public.questions as q on q.id = aq.question_id
    where aq.question_id is null
       or coalesce(
         (answer.value ->> 'selected_option_index') !~ '^[0-9]+$',
         true
       )
       or (answer.value ->> 'selected_option_index')::integer >=
          jsonb_array_length(q.options)
  ) then
    raise exception 'Pilihan jawaban tidak sesuai dengan soal.'
      using errcode = '22023';
  end if;

  select count(*)::smallint into v_score
  from jsonb_array_elements(p_answers) as answer(value)
  join public.practice_assignment_questions as aq
    on aq.assignment_id = p_assignment_id
   and aq.question_id = (answer.value ->> 'question_id')::uuid
  join public.questions as q on q.id = aq.question_id
  where (answer.value ->> 'selected_option_index')::integer =
    q.correct_option_index;

  insert into public.practice_attempts (
    assignment_id, parent_id, score, total_questions, answers
  )
  values (p_assignment_id, auth.uid(), v_score, v_expected_count, p_answers)
  returning id, submitted_at into v_attempt_id, v_submitted_at;

  return jsonb_build_object(
    'id', v_attempt_id,
    'score', v_score,
    'total_questions', v_expected_count,
    'submitted_at', v_submitted_at
  );
end;
$$;

create or replace function public.list_parent_practice_assignments()
returns table (
  assignment_id uuid,
  title text,
  subject text,
  grade_level smallint,
  teacher_name text,
  created_at timestamptz,
  latest_score smallint,
  latest_total smallint,
  attempt_count bigint
)
language plpgsql
security definer
stable
set search_path = public
as $$
begin
  if auth.uid() is null or public.user_role() <> 'orang_tua' then
    raise exception 'Hanya orang tua yang dapat melihat tugas latihan.'
      using errcode = '42501';
  end if;

  return query
  select a.id, a.title, a.subject, a.grade_level, p.full_name, a.created_at,
         latest.score, latest.total_questions, counts.attempt_count
  from public.practice_assignments as a
  join public.profiles as p on p.id = a.teacher_id
  left join lateral (
    select attempt.score, attempt.total_questions
    from public.practice_attempts as attempt
    where attempt.assignment_id = a.id
      and attempt.parent_id = auth.uid()
    order by attempt.submitted_at desc
    limit 1
  ) as latest on true
  left join lateral (
    select count(*) as attempt_count
    from public.practice_attempts as attempt
    where attempt.assignment_id = a.id
      and attempt.parent_id = auth.uid()
  ) as counts on true
  where a.parent_id = auth.uid()
  order by a.created_at desc;
end;
$$;

create or replace function public.list_teacher_practice_assignments()
returns table (
  assignment_id uuid,
  title text,
  subject text,
  grade_level smallint,
  parent_name text,
  created_at timestamptz,
  latest_score smallint,
  latest_total smallint,
  best_score smallint,
  attempt_count bigint
)
language plpgsql
security definer
stable
set search_path = public
as $$
begin
  if auth.uid() is null or public.user_role() <> 'pengajar' then
    raise exception 'Hanya pengajar yang dapat melihat hasil latihan.'
      using errcode = '42501';
  end if;

  return query
  select a.id, a.title, a.subject, a.grade_level, p.full_name, a.created_at,
         latest.score, latest.total_questions, best.score, counts.attempt_count
  from public.practice_assignments as a
  join public.profiles as p on p.id = a.parent_id
  left join lateral (
    select attempt.score, attempt.total_questions
    from public.practice_attempts as attempt
    where attempt.assignment_id = a.id
    order by attempt.submitted_at desc
    limit 1
  ) as latest on true
  left join lateral (
    select max(attempt.score)::smallint as score
    from public.practice_attempts as attempt
    where attempt.assignment_id = a.id
  ) as best on true
  left join lateral (
    select count(*) as attempt_count
    from public.practice_attempts as attempt
    where attempt.assignment_id = a.id
  ) as counts on true
  where a.teacher_id = auth.uid()
  order by a.created_at desc;
end;
$$;

revoke all on function public.teacher_practice_recipients() from public, anon;
revoke all on function public.teacher_assigned_question_ids() from public, anon;
revoke all on function public.create_practice_assignment(uuid, text, uuid[]) from public, anon;
revoke all on function public.get_assigned_practice(uuid) from public, anon;
revoke all on function public.submit_practice_attempt(uuid, jsonb) from public, anon;
revoke all on function public.list_parent_practice_assignments() from public, anon;
revoke all on function public.list_teacher_practice_assignments() from public, anon;

grant execute on function public.teacher_practice_recipients() to authenticated;
grant execute on function public.teacher_assigned_question_ids() to authenticated;
grant execute on function public.create_practice_assignment(uuid, text, uuid[]) to authenticated;
grant execute on function public.get_assigned_practice(uuid) to authenticated;
grant execute on function public.submit_practice_attempt(uuid, jsonb) to authenticated;
grant execute on function public.list_parent_practice_assignments() to authenticated;
grant execute on function public.list_teacher_practice_assignments() to authenticated;

commit;
