-- SAMPLE undergraduate programmes, one or more per department, inferred from the
-- departments in the CPGS 2025/2026 advert. Every row is flagged is_sample until the
-- Academic Office supplies the official undergraduate list. Correct through the staff area.

insert into public.departments (faculty_id, code, name, is_sample)
select f.id, 'SOCTOU', 'Department of Tourism', true from public.faculties f where f.code = 'SOC'
on conflict do nothing;

insert into public.programmes (department_id, code, name, award_title, level, is_sample)
select d.id, v.code, v.name, v.award_title, 'undergraduate', true from (values
  ('AGRAEE', 'BAGR-AEE', 'Agricultural Economics and Extension', 'Bachelor of Agriculture (B.Agric.)'),
  ('AGRAGN', 'BAGR-AGN', 'Agronomy', 'Bachelor of Agriculture (B.Agric.)'),
  ('AGRASP', 'BAGR-ASP', 'Animal Science', 'Bachelor of Agriculture (B.Agric.)'),
  ('AGRFWM', 'BAGR-FWM', 'Forestry and Wildlife Management', 'Bachelor of Agriculture (B.Agric.)'),
  ('AGRSSC', 'BAGR-SSC', 'Soil Science', 'Bachelor of Agriculture (B.Agric.)'),
  ('ARTARB', 'BA-ARB', 'Arabic', 'Bachelor of Arts (B.A.)'),
  ('ARTENG', 'BA-ENG', 'English', 'Bachelor of Arts (B.A.)'),
  ('ARTHIS', 'BA-HIS', 'History and International Studies', 'Bachelor of Arts (B.A.)'),
  ('ARTISL', 'BA-ISL', 'Islamic Studies', 'Bachelor of Arts (B.A.)'),
  ('ARTLNG', 'BA-HAU', 'Hausa', 'Bachelor of Arts (B.A.)'),
  ('ARTLNG', 'BA-FRE', 'French', 'Bachelor of Arts (B.A.)'),
  ('ARTPHL', 'BA-PHL', 'Philosophy', 'Bachelor of Arts (B.A.)'),
  ('ARTREL', 'BA-CRS', 'Christian Religious Studies', 'Bachelor of Arts (B.A.)'),
  ('ARTTFS', 'BA-TFS', 'Theatre and Film Studies', 'Bachelor of Arts (B.A.)'),
  ('EDUASE', 'BAED-ENG', 'English', 'Bachelor of Arts Education (B.A.(Ed.))'),
  ('EDUASE', 'BAED-SST', 'Social Studies', 'Bachelor of Arts Education (B.A.(Ed.))'),
  ('EDUASE', 'BAED-HIS', 'History', 'Bachelor of Arts Education (B.A.(Ed.))'),
  ('EDUASE', 'BAED-CRS', 'Christian Religious Studies', 'Bachelor of Arts Education (B.A.(Ed.))'),
  ('EDUASE', 'BAED-IRS', 'Islamic Religious Studies', 'Bachelor of Arts Education (B.A.(Ed.))'),
  ('EDUASE', 'BSCED-ECO', 'Economics', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUASE', 'BSCED-GEO', 'Geography', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUASE', 'BSCED-POL', 'Political Science', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUEFD', 'BED-GC', 'Guidance and Counselling', 'Bachelor of Education (B.Ed.)'),
  ('EDUEFD', 'BED-EM', 'Educational Management', 'Bachelor of Education (B.Ed.)'),
  ('EDUHKH', 'BSCED-HK', 'Human Kinetics', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUHKH', 'BSCED-HE', 'Health Education', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDULIS', 'BLIS-LIS', 'Library and Information Science', 'Bachelor of Library and Information Science (B.L.I.S.)'),
  ('EDUSCE', 'BSCED-BIO', 'Biology', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUSCE', 'BSCED-CHM', 'Chemistry', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUSCE', 'BSCED-PHY', 'Physics', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUSCE', 'BSCED-MTH', 'Mathematics', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUSCE', 'BSCED-CSC', 'Computer Science', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUVTE', 'BSCED-AGE', 'Agricultural Education', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('EDUVTE', 'BSCED-BUS', 'Business Education', 'Bachelor of Science Education (B.Sc.(Ed.))'),
  ('ENGABE', 'BENG-ABE', 'Agricultural and Bio-Resources Engineering', 'Bachelor of Engineering (B.Eng.)'),
  ('ENGCVE', 'BENG-CVE', 'Civil Engineering', 'Bachelor of Engineering (B.Eng.)'),
  ('ENGEEE', 'BENG-EEE', 'Electrical and Electronic Engineering', 'Bachelor of Engineering (B.Eng.)'),
  ('ENGMEE', 'BENG-MEE', 'Mechanical Engineering', 'Bachelor of Engineering (B.Eng.)'),
  ('HSCEHS', 'BSC-EHS', 'Environmental Health', 'Bachelor of Science (B.Sc.)'),
  ('HSCPBH', 'BSC-PBH', 'Public Health', 'Bachelor of Science (B.Sc.)'),
  ('IPSCMPCS', 'BSC-PCS', 'Peace and Conflict Studies', 'Bachelor of Science (B.Sc.)'),
  ('MCSMAC', 'BSC-MAC', 'Mass Communication', 'Bachelor of Science (B.Sc.)'),
  ('MGTACC', 'BSC-ACC', 'Accounting', 'Bachelor of Science (B.Sc.)'),
  ('MGTBUS', 'BSC-BUS', 'Business Administration', 'Bachelor of Science (B.Sc.)'),
  ('MGTPAD', 'BSC-PAD', 'Public Administration', 'Bachelor of Science (B.Sc.)'),
  ('SCIBIO', 'BSC-BIO', 'Biology', 'Bachelor of Science (B.Sc.)'),
  ('SCIBIO', 'BSC-MCB', 'Microbiology', 'Bachelor of Science (B.Sc.)'),
  ('SCICHM', 'BSC-CHM', 'Chemistry', 'Bachelor of Science (B.Sc.)'),
  ('SCICHM', 'BSC-ICH', 'Industrial Chemistry', 'Bachelor of Science (B.Sc.)'),
  ('SCICSC', 'BSC-CSC', 'Computer Science', 'Bachelor of Science (B.Sc.)'),
  ('SCIMTS', 'BSC-MTH', 'Mathematics', 'Bachelor of Science (B.Sc.)'),
  ('SCIMTS', 'BSC-STA', 'Statistics', 'Bachelor of Science (B.Sc.)'),
  ('SCIPHY', 'BSC-PHY', 'Physics', 'Bachelor of Science (B.Sc.)'),
  ('SOCECO', 'BSC-ECO', 'Economics', 'Bachelor of Science (B.Sc.)'),
  ('SOCGEO', 'BSC-GEO', 'Geography', 'Bachelor of Science (B.Sc.)'),
  ('SOCPOL', 'BSC-POL', 'Political Science', 'Bachelor of Science (B.Sc.)'),
  ('SOCSOC', 'BSC-SOC', 'Sociology', 'Bachelor of Science (B.Sc.)'),
  ('SOCTOU', 'BSC-THM', 'Tourism and Hospitality Management', 'Bachelor of Science (B.Sc.)')
) as v(dept, code, name, award_title)
join public.departments d on d.code = v.dept
on conflict do nothing;
