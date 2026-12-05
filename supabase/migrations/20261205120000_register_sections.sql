-- Undergraduate and postgraduate sections in one register.
--
-- * A record's section comes from its programme's level (undergraduate, or PGD /
--   Masters / PhD for postgraduate). Nothing is stored twice.
-- * Staff accounts can be limited to one section (null = all sections). Row-level
--   security and every workflow function enforce it.
-- * Degree classes and uploads carry a section. Undergraduate classes are added.
-- * Undergraduate certificates get serials TSU/YYYY/NNNNNN; postgraduate keep TSU/PG/YYYY/NNNNNN.
-- * The public result now says which section a record under review belongs to,
--   so the page can point to the right office. Still nothing else for records
--   that aren't verified.

create type public.register_section as enum ('undergraduate', 'postgraduate');

create function private.section_of(p_level public.programme_level) returns public.register_section
language sql immutable set search_path = '' as $$
  select case when p_level = 'undergraduate' then 'undergraduate'::public.register_section else 'postgraduate'::public.register_section end
$$;

-- ------------------------------------------------------------ staff sections
alter table public.profiles add column section public.register_section;
comment on column public.profiles.section is 'Section this account works in; null means all sections.';

create function private.my_section() returns public.register_section
language sql stable security definer set search_path = '' as $$
  select p.section from public.profiles p where p.user_id = auth.uid() and p.active
$$;

create function private.section_ok(p_section public.register_section) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.my_section() is null or p_section = private.my_section()
$$;

create function private.record_in_my_section(p_programme_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.my_section() is null
      or exists (select 1 from public.programmes p
                 where p.id = p_programme_id and private.section_of(p.level) = private.my_section())
$$;

-- Programme ids the caller may work with, for row-level security.
create function private.my_programme_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select p.id from public.programmes p
  where private.my_section() is null or private.section_of(p.level) = private.my_section()
$$;

drop function public.save_staff_profile(uuid, text, text, public.app_role, boolean);
create function public.save_staff_profile(
  p_user_id uuid, p_full_name text, p_email text, p_role public.app_role, p_active boolean default true,
  p_section public.register_section default null
) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require(private.is_admin(), 'Only an Admin can manage staff accounts');
  perform private.require(private.my_section() is null, 'Only an Admin for all sections can manage staff accounts');
  perform private.require(exists (select 1 from auth.users where id = p_user_id), 'No sign-in account exists for that user');
  perform private.require(not (p_user_id = auth.uid() and (p_role <> 'admin' or not p_active or p_section is not null)),
    'You can’t remove your own Admin access. Ask another Admin.');
  insert into public.profiles (user_id, full_name, email, role, active, section)
  values (p_user_id, trim(p_full_name), lower(trim(p_email)), p_role, p_active, p_section)
  on conflict (user_id) do update
    set full_name = excluded.full_name, email = excluded.email, role = excluded.role,
        active = excluded.active, section = excluded.section;
end $$;

-- ------------------------------------------------------------ records
drop policy "Staff read records" on public.graduates;
drop policy "Officers add pending records" on public.graduates;
drop policy "Officers edit pending records" on public.graduates;
create policy "Staff read records in their section" on public.graduates for select to authenticated
  using ((select private.is_staff()) and programme_id in (select private.my_programme_ids()));
create policy "Officers add pending records in their section" on public.graduates for insert to authenticated
  with check ((select private.can_write()) and status = 'pending' and programme_id in (select private.my_programme_ids()));
create policy "Officers edit pending records in their section" on public.graduates for update to authenticated
  using ((select private.can_write()) and status = 'pending' and programme_id in (select private.my_programme_ids()))
  with check ((select private.can_write()) and status = 'pending' and programme_id in (select private.my_programme_ids()));

drop policy "Audit visibility" on public.audit_log;
create policy "Audit visibility" on public.audit_log for select to authenticated
  using ((select private.is_admin()) and (select private.my_section()) is null
         or ((select private.is_staff()) and table_name = 'graduates' and row_id in (select g.id from public.graduates g)));

-- ------------------------------------------------------------ uploads
alter table public.import_batches add column section public.register_section not null default 'postgraduate';
alter table public.import_batches alter column section drop default;
drop policy "Staff read imports" on public.import_batches;
drop policy "Staff read import changes" on public.import_batch_changes;
create policy "Staff read imports in their section" on public.import_batches for select to authenticated
  using ((select private.is_staff()) and private.section_ok(section));
create policy "Staff read import changes in their section" on public.import_batch_changes for select to authenticated
  using ((select private.is_staff()) and batch_id in (select b.id from public.import_batches b));

-- ------------------------------------------------------------ degree classes
alter table public.degree_classes add column section public.register_section;
comment on column public.degree_classes.section is 'Section the class is used in; null means both.';
alter table public.degree_classes drop constraint degree_classes_label_level_key;
alter table public.degree_classes add constraint degree_classes_label_level_section_key unique nulls not distinct (label, level, section);
update public.degree_classes set section = 'postgraduate' where section is null and level is distinct from 'undergraduate';
update public.degree_classes set section = 'undergraduate' where level = 'undergraduate';
insert into public.degree_classes (label, level, section, sort_order) values
  ('First Class', 'undergraduate', 'undergraduate', 10),
  ('Second Class Upper', 'undergraduate', 'undergraduate', 20),
  ('Second Class Lower', 'undergraduate', 'undergraduate', 30),
  ('Third Class', 'undergraduate', 'undergraduate', 40),
  ('Pass', 'undergraduate', 'undergraduate', 50)
on conflict do nothing;

-- ------------------------------------------------------------ workflow functions
create function private.assert_my_section(p_ids uuid[]) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (select 1 from public.graduates g where g.id = any(p_ids) and not private.record_in_my_section(g.programme_id)) then
    raise exception using errcode = '42501', message = 'Some selected records belong to a section your account can’t work in';
  end if;
end $$;

create or replace function public.approve_records(
  p_ids uuid[], p_senate_approval_date date, p_graduation_session text default null, p_key_id text default null
) returns integer language plpgsql security definer set search_path = '' as $$
declare
  v_row   record;
  v_n     integer := 0;
  v_next  integer;
  v_year  text;
  v_session text := nullif(trim(coalesce(p_graduation_session, '')), '');
begin
  perform private.require(private.can_write(), 'Only Records Officers and Admins can approve records');
  perform private.require(coalesce(array_length(p_ids, 1), 0) between 1 and 5000, 'Select between 1 and 5,000 records');
  perform private.require(p_senate_approval_date is not null, 'Enter the Senate approval date');
  perform private.require(p_senate_approval_date <= current_date, 'The Senate approval date can’t be in the future');
  if exists (select 1 from public.graduates where id = any(p_ids) and status <> 'pending') then
    raise exception 'Some selected records are already approved. Refresh and try again.';
  end if;
  if (select count(*) from public.graduates where id = any(p_ids)) <> (select count(distinct x) from unnest(p_ids) x) then
    raise exception 'Some selected records no longer exist. Refresh and try again.';
  end if;
  perform private.assert_my_section(p_ids);
  perform private.assert_not_own(p_ids, 'approve');
  if exists (select 1 from public.graduates where id = any(p_ids) and coalesce(v_session, graduation_session) is null) then
    raise exception 'Some selected records have no graduation session. Enter one to apply to all.';
  end if;
  if exists (select 1 from public.graduates where id = any(p_ids) and source = 'live') then
    perform private.require(coalesce(trim(p_key_id), '') <> '', 'A signing key id is required to issue certificates');
  end if;

  perform private.begin_action('approve');
  v_year := extract(year from p_senate_approval_date)::text;
  for v_row in
    select g.id, g.source, private.section_of(p.level) as section
    from public.graduates g join public.programmes p on p.id = g.programme_id
    where g.id = any(p_ids) order by g.full_name, g.reg_number for update of g
  loop
    if v_row.source = 'live' then
      insert into public.serial_counters as s (series, last_value)
      values (case when v_row.section = 'undergraduate' then 'UG-' else 'PG-' end || v_year, 1)
      on conflict (series) do update set last_value = s.last_value + 1
      returning last_value into v_next;
    end if;
    update public.graduates g
    set status = 'approved',
        senate_approval_date = p_senate_approval_date,
        graduation_session = coalesce(v_session, g.graduation_session),
        approved_by = auth.uid(),
        approved_at = now(),
        certificate_serial = case when v_row.source = 'live' then
          case when v_row.section = 'undergraduate' then 'TSU/' else 'TSU/PG/' end || v_year || '/' || lpad(v_next::text, 6, '0') end,
        verify_code = case when v_row.source = 'live' then private.new_verify_code() end,
        key_id = case when v_row.source = 'live' then trim(p_key_id) end
    where g.id = v_row.id;
    v_n := v_n + 1;
  end loop;
  perform private.begin_action('');
  return v_n;
end $$;

create or replace function public.verify_records(p_ids uuid[]) returns integer
language plpgsql security definer set search_path = '' as $$
declare v_n integer;
begin
  perform private.require(private.can_write(), 'Only Records Officers and Admins can verify records');
  perform private.require(coalesce(array_length(p_ids, 1), 0) between 1 and 5000, 'Select between 1 and 5,000 records');
  if exists (select 1 from public.graduates where id = any(p_ids) and verification_status = 'verified') then
    raise exception 'Some selected records are already verified. Refresh and try again.';
  end if;
  perform private.assert_my_section(p_ids);
  perform private.assert_not_own(p_ids, 'verify');
  perform private.begin_action('verify');
  update public.graduates
  set verification_status = 'verified', verified_by = auth.uid(), verified_at = now()
  where id = any(p_ids);
  get diagnostics v_n = row_count;
  perform private.begin_action('');
  return v_n;
end $$;

create or replace function public.update_approved_record(p_id uuid, p_changes jsonb, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_old public.graduates;
  allowed constant text[] := array['full_name', 'reg_number', 'programme_id', 'cgpa', 'class_id', 'remark',
                                   'graduation_session', 'senate_approval_date'];
  k text;
begin
  perform private.require(private.can_write(), 'Only Records Officers and Admins can edit records');
  perform private.require(length(trim(coalesce(p_reason, ''))) >= 5, 'Give a reason for changing an approved record');
  select * into v_old from public.graduates where id = p_id for update;
  if not found then raise exception 'Record not found'; end if;
  perform private.require(private.record_in_my_section(v_old.programme_id), 'This record belongs to a section your account can’t work in');
  if v_old.status <> 'approved' then raise exception 'This record is not approved; edit it normally'; end if;
  for k in select jsonb_object_keys(p_changes) loop
    if not k = any(allowed) then raise exception 'The field % can’t be changed here', k; end if;
  end loop;
  if p_changes ? 'programme_id' then
    perform private.require(
      (select private.section_of(p.level) from public.programmes p where p.id = (p_changes ->> 'programme_id')::uuid)
        = (select private.section_of(p.level) from public.programmes p where p.id = v_old.programme_id),
      'An approved record can’t be moved between undergraduate and postgraduate');
  end if;

  perform private.begin_action('edit_approved', trim(p_reason));
  update public.graduates g set
    full_name            = case when p_changes ? 'full_name' then p_changes ->> 'full_name' else g.full_name end,
    reg_number           = case when p_changes ? 'reg_number' then p_changes ->> 'reg_number' else g.reg_number end,
    programme_id         = case when p_changes ? 'programme_id' then (p_changes ->> 'programme_id')::uuid else g.programme_id end,
    cgpa                 = case when p_changes ? 'cgpa' then (p_changes ->> 'cgpa')::numeric else g.cgpa end,
    class_id             = case when p_changes ? 'class_id' then (p_changes ->> 'class_id')::uuid else g.class_id end,
    remark               = case when p_changes ? 'remark' then p_changes ->> 'remark' else g.remark end,
    graduation_session   = case when p_changes ? 'graduation_session' then p_changes ->> 'graduation_session' else g.graduation_session end,
    senate_approval_date = case when p_changes ? 'senate_approval_date' then (p_changes ->> 'senate_approval_date')::date else g.senate_approval_date end
  where g.id = p_id;
  perform private.begin_action('');
end $$;

create or replace function public.delete_record(p_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.require(private.is_admin(), 'Only an Admin can delete records');
  perform private.require(length(trim(coalesce(p_reason, ''))) >= 5, 'Give a reason for deleting this record');
  perform private.assert_my_section(array[p_id]);
  perform private.begin_action('delete', trim(p_reason));
  delete from public.graduates where id = p_id;
  if not found then raise exception 'Record not found'; end if;
  perform private.begin_action('');
end $$;

create or replace function public.undo_import(p_batch_id uuid, p_reason text) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  v_batch   public.import_batches;
  v_blocked text;
  v_n       integer;
begin
  perform private.require(private.is_admin(), 'Only an Admin can undo an import');
  perform private.require(length(trim(coalesce(p_reason, ''))) >= 5, 'Give a reason for undoing this import');
  select * into v_batch from public.import_batches where id = p_batch_id for update;
  if not found then raise exception 'Import not found'; end if;
  perform private.require(private.section_ok(v_batch.section), 'This upload belongs to a section your account can’t work in');
  if v_batch.status = 'undone' then raise exception 'This import was already undone'; end if;

  select string_agg(coalesce(g.reg_number, '(deleted record)'), ', ') into v_blocked
  from (
    select c.graduate_id from public.import_batch_changes c
    left join public.graduates g on g.id = c.graduate_id
    where c.batch_id = p_batch_id and (g.id is null or g.updated_at <> v_batch.uploaded_at)
    limit 10
  ) x left join public.graduates g on g.id = x.graduate_id;
  if v_blocked is not null then
    raise exception using errcode = '42501',
      message = 'These records changed after the import, so it can’t be undone automatically: ' || v_blocked;
  end if;

  perform private.begin_action('undo_import', trim(p_reason));
  delete from public.graduates g using public.import_batch_changes c
  where c.batch_id = p_batch_id and c.action = 'created' and g.id = c.graduate_id;
  get diagnostics v_n = row_count;

  update public.graduates g set
    full_name = b.full_name, programme_id = b.programme_id, cgpa = b.cgpa, class_id = b.class_id, remark = b.remark,
    graduation_session = b.graduation_session, senate_approval_date = b.senate_approval_date, updated_by = b.updated_by
  from public.import_batch_changes c, jsonb_populate_record(null::public.graduates, c.before) b
  where c.batch_id = p_batch_id and c.action = 'updated' and g.id = c.graduate_id;

  update public.import_batches
  set status = 'undone', undone_by = auth.uid(), undone_at = now(), undo_reason = trim(p_reason)
  where id = p_batch_id;
  perform private.begin_action('');
  return v_n;
end $$;

create or replace function public.commit_import(
  p_file_name text, p_source public.record_source, p_rows jsonb,
  p_column_mapping jsonb default '{}'::jsonb, p_shared_values jsonb default '{}'::jsonb,
  p_report jsonb default '[]'::jsonb, p_skipped integer default 0, p_rejected integer default 0
) returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_batch   uuid;
  v_problem text;
  v_created integer;
  v_updated integer;
  v_section public.register_section;
  v_sections integer;
begin
  perform private.require(private.can_write(), 'Only Records Officers and Admins can upload records');
  perform private.require(jsonb_typeof(p_rows) = 'array', 'No rows to import');
  perform private.require(jsonb_array_length(p_rows) between 1 and 10000, 'Upload between 1 and 10,000 records at a time');

  create temp table if not exists pg_temp.import_rows (
    n integer, row_label text, action text, copies integer, full_name text, reg_number text, programme_id uuid, cgpa numeric,
    class_id uuid, remark text, graduation_session text, senate_approval_date date
  ) on commit drop;
  truncate pg_temp.import_rows;

  -- Parse. A malformed value stops the import with the row it came from.
  begin
    insert into pg_temp.import_rows
    select x.n,
           coalesce(nullif(r ->> 'row', ''), x.n::text),
           coalesce(nullif(r ->> 'action', ''), 'create'),
           0,
           regexp_replace(trim(coalesce(r ->> 'full_name', '')), '\s+', ' ', 'g'),
           private.normalise_reg(r ->> 'reg_number'),
           nullif(r ->> 'programme_id', '')::uuid,
           nullif(r ->> 'cgpa', '')::numeric,
           nullif(r ->> 'class_id', '')::uuid,
           nullif(trim(coalesce(r ->> 'remark', '')), ''),
           nullif(trim(coalesce(r ->> 'graduation_session', '')), ''),
           nullif(r ->> 'senate_approval_date', '')::date
    from jsonb_array_elements(p_rows) with ordinality as x(r, n);
  exception when invalid_text_representation or datetime_field_overflow or invalid_datetime_format or numeric_value_out_of_range then
    raise exception 'A value in the file couldn’t be read (%). Check the preview and try again.', sqlerrm;
  end;

  update pg_temp.import_rows i set copies = c.k
  from (select reg_number, count(*) k from pg_temp.import_rows group by reg_number) c
  where c.reg_number = i.reg_number;
  analyze pg_temp.import_rows;

  -- Check every row; report the first few problems by row number.
  select string_agg(msg, '; ' order by n) into v_problem from (
    select n, msg from (
      select n, 'Row ' || row_label || ': ' || m as msg
      from pg_temp.import_rows i,
      lateral (values
        (case when action not in ('create', 'update') then 'unknown action ' || action end),
        (case when length(full_name) < 3 then 'name is missing' end),
        (case when reg_number !~ '^[A-Z0-9][A-Z0-9/.-]{2,39}$' then 'registration number is missing or has invalid characters' end),
        (case when programme_id is null then 'programme is missing'
              when not exists (select 1 from public.programmes p where p.id = i.programme_id) then 'programme no longer exists' end),
        (case when class_id is not null and not exists (select 1 from public.degree_classes c where c.id = i.class_id) then 'class of degree no longer exists' end),
        (case when cgpa is not null and (cgpa < 0 or cgpa > 5) then 'CGPA must be between 0.00 and 5.00' end),
        (case when graduation_session is null then null
              when graduation_session !~ '^\d{4}/\d{4}$' then 'session must be two consecutive years, like 2024/2025'
              when split_part(graduation_session, '/', 2)::int <> split_part(graduation_session, '/', 1)::int + 1
              then 'session must be two consecutive years, like 2024/2025' end),
        (case when senate_approval_date > current_date then 'Senate approval date is in the future'
              when senate_approval_date < date '2008-01-01' then 'Senate approval date is before 2008' end),
        (case when copies > 1
              then reg_number || ' appears more than once in the file' end),
        (case when action = 'create' and exists (select 1 from public.graduates g where g.reg_number = i.reg_number)
              then reg_number || ' is already in the register; choose update or skip' end),
        (case when action = 'update' and not exists (select 1 from public.graduates g where g.reg_number = i.reg_number)
              then reg_number || ' is not in the register, so it can’t be updated' end),
        (case when action = 'update' and exists (select 1 from public.graduates g where g.reg_number = i.reg_number and g.status <> 'pending')
              then reg_number || ' is already approved; change it from its record page with a reason' end)
      ) as v(m)
      where m is not null
    ) all_problems
    order by n
    limit 5
  ) first_problems;
  if v_problem is not null then
    raise exception 'Nothing was imported. %', v_problem using errcode = '22023';
  end if;

  -- One section per file, and only the caller's own section.
  select count(distinct private.section_of(p.level)), min(private.section_of(p.level)::text)::public.register_section
    into v_sections, v_section
  from pg_temp.import_rows i join public.programmes p on p.id = i.programme_id;
  if v_sections > 1 then
    raise exception 'Nothing was imported. A file can’t mix undergraduate and postgraduate records; upload them separately.' using errcode = '22023';
  end if;
  perform private.require(private.section_ok(v_section), 'Your account can only upload records for its own section');
  if exists (select 1 from public.graduates g join pg_temp.import_rows i on i.reg_number = g.reg_number and i.action = 'update'
             where not private.record_in_my_section(g.programme_id)) then
    raise exception 'Nothing was imported. Some records to update belong to the other section.' using errcode = '22023';
  end if;

  perform private.begin_action('import');
  insert into public.import_batches (file_name, source, section, uploaded_by, column_mapping, shared_values, report, skipped_count, rejected_count)
  values (left(p_file_name, 255), p_source, coalesce(v_section, 'postgraduate'), auth.uid(), p_column_mapping, p_shared_values, p_report,
          greatest(p_skipped, 0), greatest(p_rejected, 0))
  returning id into v_batch;

  -- Updates: keep the old values for undo, then apply.
  insert into public.import_batch_changes (batch_id, graduate_id, action, before)
  select v_batch, g.id, 'updated', to_jsonb(g)
  from public.graduates g join pg_temp.import_rows i on i.reg_number = g.reg_number and i.action = 'update';

  update public.graduates g set
    full_name = i.full_name, programme_id = i.programme_id, cgpa = i.cgpa, class_id = i.class_id, remark = i.remark,
    graduation_session = i.graduation_session, senate_approval_date = i.senate_approval_date
  from pg_temp.import_rows i
  where i.action = 'update' and g.reg_number = i.reg_number and g.status = 'pending';
  get diagnostics v_updated = row_count;

  -- New records, all pending.
  with created as (
    insert into public.graduates (full_name, reg_number, programme_id, cgpa, class_id, remark, graduation_session,
                                  senate_approval_date, status, source, import_batch_id, created_by, updated_by)
    select full_name, reg_number, programme_id, cgpa, class_id, remark, graduation_session, senate_approval_date,
           'pending', p_source, v_batch, auth.uid(), auth.uid()
    from pg_temp.import_rows where action = 'create' order by n
    returning id
  )
  insert into public.import_batch_changes (batch_id, graduate_id, action)
  select v_batch, id, 'created' from created;
  get diagnostics v_created = row_count;

  update public.import_batches set accepted_count = v_created, updated_count = v_updated where id = v_batch;
  perform private.begin_action('');
  return v_batch;
end $$;


-- ------------------------------------------------------------ dashboard
drop function public.register_stats();
create function public.register_stats(p_section public.register_section default null) returns jsonb
language sql stable security invoker set search_path = '' as $$
  with g as (
    select g.*, f.name as faculty_name
    from public.graduates g
    join public.programmes pr on pr.id = g.programme_id
    join public.departments d on d.id = pr.department_id
    join public.faculties f on f.id = d.faculty_id
    where p_section is null or private.section_of(pr.level) = p_section
  )
  select jsonb_build_object(
    'total',             (select count(*) from g),
    'pending',           (select count(*) from g where status = 'pending'),
    'approved',          (select count(*) from g where status = 'approved'),
    'legacy_unverified', (select count(*) from g where source = 'legacy' and verification_status = 'unverified'),
    'sample',            (select count(*) from g where is_sample),
    'by_session', coalesce((
      select jsonb_agg(jsonb_build_object('session', s, 'approved', a, 'pending', p) order by s desc)
      from (select coalesce(graduation_session, 'Not set') s,
                   count(*) filter (where status = 'approved') a,
                   count(*) filter (where status = 'pending') p
            from g group by 1) x), '[]'::jsonb),
    'by_faculty', coalesce((
      select jsonb_agg(jsonb_build_object('faculty', faculty_name, 'approved', a, 'pending', p) order by a + p desc, faculty_name)
      from (select faculty_name,
                   count(*) filter (where status = 'approved') a,
                   count(*) filter (where status = 'pending') p
            from g group by faculty_name) y), '[]'::jsonb)
  )
$$;

-- ------------------------------------------------------------ public result
-- Same as before, plus the section for records under review (to name the right office).
create or replace function private.public_result(g public.graduates)
returns table (
  result text, full_name text, programme text, award_title text, level public.programme_level,
  faculty text, class_of_degree text, graduation_session text, senate_approval_date date,
  certificate_serial text, verify_code text
) language sql stable set search_path = '' as $$
  select
    case
      when g.id is null then 'not_found'
      when g.source = 'legacy' and not (g.status = 'approved' and g.verification_status = 'verified') then 'under_review'
      when g.status = 'approved' and g.verification_status = 'verified' then 'verified'
      else 'not_found'
    end,
    case when g.status = 'approved' and g.verification_status = 'verified' then g.full_name end,
    case when g.status = 'approved' and g.verification_status = 'verified' then p.name end,
    case when g.status = 'approved' and g.verification_status = 'verified' then p.award_title end,
    case when g.status = 'approved' and g.verification_status = 'verified'
           or (g.source = 'legacy' and g.id is not null) then p.level end,
    case when g.status = 'approved' and g.verification_status = 'verified' then f.name end,
    case when g.status = 'approved' and g.verification_status = 'verified' then dc.label end,
    case when g.status = 'approved' and g.verification_status = 'verified' then g.graduation_session end,
    case when g.status = 'approved' and g.verification_status = 'verified' then g.senate_approval_date end,
    case when g.status = 'approved' and g.verification_status = 'verified' then g.certificate_serial end,
    case when g.status = 'approved' and g.verification_status = 'verified' then g.verify_code end
  from (select 1) one
  left join public.programmes p on p.id = g.programme_id
  left join public.departments d on d.id = p.department_id
  left join public.faculties f on f.id = d.faculty_id
  left join public.degree_classes dc on dc.id = g.class_id
$$;

-- ------------------------------------------------------------ grants
revoke execute on function private.section_of(public.programme_level), private.my_section(),
  private.section_ok(public.register_section), private.record_in_my_section(uuid), private.my_programme_ids(),
  private.assert_my_section(uuid[]) from public, anon, authenticated;
-- Used inside row-level security and the invoker-rights dashboard function.
grant execute on function private.section_of(public.programme_level), private.my_section(),
  private.section_ok(public.register_section), private.my_programme_ids() to authenticated;
revoke execute on function public.save_staff_profile(uuid, text, text, public.app_role, boolean, public.register_section) from public, anon;
revoke execute on function public.register_stats(public.register_section) from public, anon;
revoke execute on function public.commit_import(text, public.record_source, jsonb, jsonb, jsonb, jsonb, integer, integer) from public, anon;
grant execute on function public.save_staff_profile(uuid, text, text, public.app_role, boolean, public.register_section) to authenticated;
grant execute on function public.register_stats(public.register_section) to authenticated;
grant execute on function public.commit_import(text, public.record_source, jsonb, jsonb, jsonb, jsonb, integer, integer) to authenticated;

create index programmes_level_idx on public.programmes (level);
