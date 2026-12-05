-- Undergraduate / postgraduate sections. Runs after 10_register_test.sql and the undergraduate seed.
\set ON_ERROR_STOP on

reset role;
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-0000000000b1', 'ug.one@tsu.test'),
  ('00000000-0000-0000-0000-0000000000b2', 'ug.two@tsu.test'),
  ('00000000-0000-0000-0000-0000000000b3', 'pg.one@tsu.test');
insert into public.profiles (user_id, full_name, email, role, section) values
  ('00000000-0000-0000-0000-0000000000b1', 'UG Officer One', 'ug.one@tsu.test', 'records_officer', 'undergraduate'),
  ('00000000-0000-0000-0000-0000000000b2', 'UG Officer Two', 'ug.two@tsu.test', 'records_officer', 'undergraduate'),
  ('00000000-0000-0000-0000-0000000000b3', 'PG Officer One', 'pg.one@tsu.test', 'records_officer', 'postgraduate');

create function pg_temp.as_user(uid text) returns void language plpgsql as $$
begin
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'aal', 'aal2', 'role', 'authenticated')::text, false);
  execute 'set role authenticated';
end $$;
create function pg_temp.check(ok boolean, what text) returns void language plpgsql as $$
begin
  if not coalesce(ok, false) then raise exception 'CHECK FAILED: %', what; end if;
end $$;
create function pg_temp.expect_error(sql text, fragment text) returns void language plpgsql as $$
begin
  execute sql;
  raise exception 'expected an error containing "%" but it succeeded: %', fragment, sql;
exception when others then
  if sqlerrm not like '%' || fragment || '%' then
    raise exception 'expected error containing "%", got "%" for: %', fragment, sqlerrm, sql;
  end if;
end $$;
create temp table sec_ids (k text primary key, v uuid);
grant all on sec_ids to authenticated;

select pg_temp.check((select count(*) from public.programmes where level = 'undergraduate') >= 50, 'undergraduate sample programmes loaded');
select pg_temp.check((select count(*) from public.degree_classes where section = 'undergraduate') = 5, 'five undergraduate classes');
select pg_temp.check((select count(*) from public.degree_classes where section = 'postgraduate') >= 4, 'postgraduate classes kept');

-- Each section sees only its own records; an all-sections officer sees both.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.check((select count(*) from public.register_view) = 12 and (select bool_and(level = 'undergraduate') from public.register_view), 'UG officer sees only undergraduate records');
select pg_temp.check((select (public.register_stats() ->> 'total')::int) = 12, 'UG officer stats cover only undergraduates');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b3');
select pg_temp.check((select bool_and(level <> 'undergraduate') from public.register_view) and (select count(*) from public.register_view) > 0, 'PG officer sees only postgraduate records');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select pg_temp.check((select count(*) from public.register_view where level = 'undergraduate') = 12
                     and (select count(*) from public.register_view where level <> 'undergraduate') > 0, 'all-sections officer sees both');
select pg_temp.check((public.register_stats('undergraduate') ->> 'total')::int = 12, 'stats filter by section');

-- Entry is limited to the officer's own section.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
with x as (
  insert into public.graduates (full_name, reg_number, programme_id, source, status)
  values ('OKON Mary Ada', 'tsu/21/csc/0999', (select id from public.programmes where code = 'BSC-CSC'), 'live', 'pending') returning id)
insert into sec_ids select 'ug_new', id from x;
select pg_temp.expect_error($$insert into public.graduates (full_name, reg_number, programme_id, source, status)
  values ('WRONG Section', 'TSU/PG/23/CS/0999', (select id from public.programmes where code = 'MSC-CS'), 'live', 'pending')$$, 'row-level security');
select pg_temp.expect_error($$update public.graduates set programme_id = (select id from public.programmes where code = 'MSC-CS')
  where id = (select v from sec_ids where k = 'ug_new')$$, 'row-level security');

-- Approval: other officer in the same section; undergraduate serial format.
select pg_temp.expect_error($$select public.approve_records(array[(select v from sec_ids where k = 'ug_new')], '2025-11-20', '2024/2025', 'k1')$$, 'another officer');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b3');
select pg_temp.expect_error($$select public.approve_records(array[(select v from sec_ids where k = 'ug_new')], '2025-11-20', '2024/2025', 'k1')$$, 'section');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b2');
select public.approve_records(array[(select v from sec_ids where k = 'ug_new')], '2025-11-20', '2024/2025', 'k1');
select pg_temp.check((select certificate_serial = 'TSU/2025/000004' from public.graduates where id = (select v from sec_ids where k = 'ug_new')), 'undergraduate serial TSU/YYYY/NNNNNN continues the counter');

-- Uploads: one section per file, and only your own.
select pg_temp.expect_error($$select public.commit_import('mixed.xlsx', 'live', jsonb_build_array(
  jsonb_build_object('full_name', 'ONE Person', 'reg_number', 'TSU/21/CSC/0901', 'programme_id', (select id from public.programmes where code = 'BSC-CSC')),
  jsonb_build_object('full_name', 'TWO Person', 'reg_number', 'TSU/PG/23/CS/0901', 'programme_id', (select id from public.programmes where code = 'MSC-CS'))))$$, 'can’t mix');
select pg_temp.expect_error($$select public.commit_import('pg.xlsx', 'live', jsonb_build_array(
  jsonb_build_object('full_name', 'TWO Person', 'reg_number', 'TSU/PG/23/CS/0902', 'programme_id', (select id from public.programmes where code = 'MSC-CS'))))$$, 'own section');
insert into sec_ids values ('ug_batch', public.commit_import('ug.xlsx', 'live', jsonb_build_array(
  jsonb_build_object('full_name', 'THREE Person', 'reg_number', 'TSU/21/CSC/0903', 'programme_id', (select id from public.programmes where code = 'BSC-CSC'),
                     'class_id', (select id from public.degree_classes where label = 'First Class')))));
select pg_temp.check((select section = 'undergraduate' from public.import_batches where id = (select v from sec_ids where k = 'ug_batch')), 'upload records its section');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b3');
select pg_temp.check(not exists (select 1 from public.import_batches where id = (select v from sec_ids where k = 'ug_batch')), 'PG officer can’t see UG uploads');
select pg_temp.check(not exists (select 1 from public.audit_log where row_id = (select v from sec_ids where k = 'ug_new')), 'PG officer can’t see UG history');

-- Staff accounts: only an all-sections Admin assigns sections.
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select public.save_staff_profile('00000000-0000-0000-0000-0000000000b3', 'PG Officer One', 'pg.one@tsu.test', 'viewer', true, 'postgraduate');
select pg_temp.check((select role = 'viewer' and section = 'postgraduate' from public.profiles where user_id = '00000000-0000-0000-0000-0000000000b3'), 'admin sets role and section');

-- Public lookups across both sections.
reset role;
set role service_role;
do $$ declare r record; begin
  select * into r from public.lookup_by_reg_and_surname('tsu/19/csc/1045', 'musa', 'ip-sec');
  perform pg_temp.check(r.result = 'verified' and r.level = 'undergraduate' and r.certificate_serial = 'TSU/2024/000001', 'UG verified via public lookup');
  select * into r from public.lookup_by_reg_and_surname('TSU/12/PAD/0311', 'Yusuf', 'ip-sec');
  perform pg_temp.check(r.result = 'under_review' and r.level = 'undergraduate' and r.full_name is null, 'UG legacy under review names its section only');
  select * into r from public.lookup_by_reg_and_surname('TSU/12/PHY/0067', 'Ishaku', 'ip-sec');
  perform pg_temp.check(r.result = 'verified', 'verified UG legacy record');
  select * into r from public.lookup_by_reg_and_surname('TSU/21/ECO/0122', 'John', 'ip-sec');
  perform pg_temp.check(r.result = 'not_found' and r.level is null, 'pending live record not found and reveals nothing');
end $$;
reset role;

select 'SECTION TESTS PASSED' as result;
