-- 12 FICTIONAL undergraduate records for testing. Not real people.
-- Removed with the others by supabase/seed/remove_sample_records.sql.
insert into public.graduates (full_name, reg_number, programme_id, cgpa, class_id, remark, graduation_session,
  senate_approval_date, status, source, is_sample, certificate_serial, verify_code, key_id, approved_at)
select v.full_name, v.reg_number, p.id, v.cgpa, dc.id, v.remark, v.graduation_session, v.senate_approval_date::date,
  v.status::public.record_status, v.source::public.record_source, true, v.certificate_serial, v.verify_code, v.key_id,
  case when v.status = 'approved' then v.senate_approval_date::date + time '12:00' end
from (values
  ('MUSA Halima Ladi',      'TSU/19/CSC/1045', 'BSC-CSC',  4.62, 'First Class',        'Graduated', '2023/2024', '2024-12-12', 'approved', 'live',   'TSU/2024/000001', 'u7kq3m9wxp2ztr4h', 'tsu-demo-2026'),
  ('DANJUMA Peter Bala',    'TSU/19/ACC/0213', 'BSC-ACC',  3.85, 'Second Class Upper', 'Graduated', '2023/2024', '2024-12-12', 'approved', 'live',   'TSU/2024/000002', 'h4nd8s2kq6wxvb3m', 'tsu-demo-2026'),
  ('ADAMU Grace Asabe',     'TSU/20/ENG/0331', 'BA-ENG',   3.12, 'Second Class Lower', 'Graduated', '2024/2025', '2025-11-20', 'approved', 'live',   'TSU/2025/000001', 'p9xc5t3ja8mz2kwe', 'tsu-demo-2026'),
  ('IBRAHIM Yusuf Tanko',   'TSU/20/CVE/0107', 'BENG-CVE', 2.41, 'Third Class',        'Graduated', '2024/2025', '2025-11-20', 'approved', 'live',   'TSU/2025/000002', 'm2rf6v9ck4xtq8sa', 'tsu-demo-2026'),
  ('BITRUS Esther Joy',     'TSU/20/MAC/0418', 'BSC-MAC',  3.67, 'Second Class Upper', 'Graduated', '2024/2025', '2025-11-20', 'approved', 'live',   'TSU/2025/000003', 'c8wq2z5hm3kd9xte', 'tsu-demo-2026'),
  ('JOHN Samuel Ngufan',    'TSU/21/ECO/0122', 'BSC-ECO',  3.20, 'Second Class Lower', 'Graduated', '2024/2025', null,         'pending',  'live',   null, null, null),
  ('ALIYU Fatima Saidu',    'TSU/21/BIO/0209', 'BSC-BIO',  4.05, 'Second Class Upper', 'Graduated', '2024/2025', null,         'pending',  'live',   null, null, null),
  ('ZAKKA Comfort Musa',    'TSU/21/AGN/0055', 'BAGR-AGN', 2.88, 'Second Class Lower', 'Graduated', '2024/2025', null,         'pending',  'live',   null, null, null),
  ('YUSUF Abdullahi Kyari', 'TSU/12/PAD/0311', 'BSC-PAD',  3.55, 'Second Class Upper', 'Graduated', '2015/2016', '2016-11-24', 'approved', 'legacy', null, null, null),
  ('GARBA Hauwa Musa',      'TSU/13/SOC/0142', 'BSC-SOC',  2.95, 'Second Class Lower', 'Graduated', '2016/2017', '2017-11-23', 'approved', 'legacy', null, null, null),
  ('ISHAKU Daniel Bala',    'TSU/12/PHY/0067', 'BSC-PHY',  4.51, 'First Class',        'Graduated', '2015/2016', '2016-11-24', 'approved', 'legacy', null, null, null),
  ('TANKO Ruth Ladi',       'TSU/14/EDU/0233', 'BED-GC',   3.30, 'Second Class Lower', 'Graduated', '2017/2018', null,         'pending',  'legacy', null, null, null)
) v(full_name, reg_number, programme_code, cgpa, class_label, remark, graduation_session, senate_approval_date,
    status, source, certificate_serial, verify_code, key_id)
join public.programmes p on p.code = v.programme_code
left join public.degree_classes dc on dc.label = v.class_label and dc.section = 'undergraduate';

-- One legacy record already checked against documents.
update public.graduates set verification_status = 'verified', verified_at = approved_at
where is_sample and reg_number = 'TSU/12/PHY/0067';

insert into public.serial_counters (series, last_value) values ('UG-2024', 2), ('UG-2025', 3)
on conflict (series) do update set last_value = greatest(public.serial_counters.last_value, excluded.last_value);
