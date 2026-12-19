-- Align legacy questions with the current app schema without replacing existing rows.
begin;

alter table public.questions
  add column if not exists grade_level smallint,
  add column if not exists correct_option_index smallint,
  add column if not exists explanation text,
  add column if not exists is_published boolean not null default true;

do $$
begin
  if exists (
    select 1
    from public.questions
    where case
      when jsonb_typeof(options) = 'array'
        then jsonb_array_length(options) < 2
      else true
    end
  ) then
    raise exception
      'Questions migration stopped: every question must have at least two JSON options.';
  end if;

  if exists (
    select 1
    from public.questions as question
    where exists (
      select 1
      from jsonb_array_elements(question.options) as option(value)
      where jsonb_typeof(option.value) <> 'string'
    )
  ) then
    raise exception
      'Questions migration stopped: every answer option must be a JSON string.';
  end if;

  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'questions'
      and column_name = 'grade'
  ) then
    execute '
      update public.questions
      set grade_level = grade
      where grade_level is null
    ';
  end if;

  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'questions'
      and column_name = 'correct_answer'
  ) then
    execute $query$
      update public.questions as question
      set correct_option_index = (
        select (answer.ordinality - 1)::smallint
        from jsonb_array_elements_text(question.options)
          with ordinality as answer(value, ordinality)
        where answer.value = question.correct_answer
        order by answer.ordinality
        limit 1
      )
      where question.correct_option_index is null
    $query$;
  end if;
end
$$;

do $$
begin
  if exists (
    select 1
    from public.questions
    where grade_level is null
       or grade_level not between 1 and 6
       or correct_option_index is null
       or correct_option_index < 0
       or correct_option_index >= jsonb_array_length(options)
  ) then
    raise exception
      'Questions migration stopped: check grade values and ensure each correct_answer exactly matches one entry in options.';
  end if;
end
$$;

alter table public.questions
  alter column grade_level set not null,
  alter column correct_option_index set not null,
  alter column is_published set default true,
  alter column is_published set not null;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.questions'::regclass
      and conname = 'questions_grade_level_range_check'
  ) then
    alter table public.questions
      add constraint questions_grade_level_range_check
      check (grade_level between 1 and 6);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.questions'::regclass
      and conname = 'questions_options_array_check'
  ) then
    alter table public.questions
      add constraint questions_options_array_check
      check (
        case
          when jsonb_typeof(options) = 'array'
            then jsonb_array_length(options) >= 2
          else false
        end
      );
  end if;

  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.questions'::regclass
      and conname = 'questions_correct_option_in_range'
  ) then
    alter table public.questions
      add constraint questions_correct_option_in_range
      check (
        case
          when jsonb_typeof(options) = 'array'
            then correct_option_index >= 0
              and correct_option_index < jsonb_array_length(options)
          else false
        end
      );
  end if;

  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'questions'
      and column_name = 'grade'
      and is_nullable = 'NO'
  ) then
    alter table public.questions alter column grade drop not null;
  end if;

  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'questions'
      and column_name = 'correct_answer'
      and is_nullable = 'NO'
  ) then
    alter table public.questions alter column correct_answer drop not null;
  end if;
end
$$;

commit;
