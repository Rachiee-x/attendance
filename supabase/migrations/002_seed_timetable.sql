-- =============================================================
-- MIGRATION 002: Timetable Seed Data
-- Sections: IIBMP and IDDMP
-- =============================================================

DO $$
DECLARE
  iibmp_id UUID;
  iddmp_id UUID;
BEGIN

SELECT id INTO iibmp_id FROM public.sections WHERE name = 'IIBMP';
SELECT id INTO iddmp_id FROM public.sections WHERE name = 'IDDMP';

-- ---------------------------------------------------------------
-- IIBMP TIMETABLE
-- day_of_week: 1=Mon 2=Tue 3=Wed 4=Thu 5=Fri
-- ---------------------------------------------------------------

-- Monday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iibmp_id, 'DBMS',            1, '10:00', '12:00', 120, true),
  (iibmp_id, 'DBMS',            1, '14:00', '15:30',  90, false),
  (iibmp_id, 'OOPJ',            1, '15:30', '17:00',  90, false)
ON CONFLICT DO NOTHING;

-- Tuesday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iibmp_id, 'German Language', 2, '10:00', '12:00', 120, true),
  (iibmp_id, 'I&E',             2, '14:00', '15:00',  60, false),
  (iibmp_id, 'DM',              2, '15:30', '17:00',  90, false)
ON CONFLICT DO NOTHING;

-- Wednesday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iibmp_id, 'COA',  3, '10:00', '11:30',  90, false),
  (iibmp_id, 'I&E',  3, '11:30', '12:30',  60, false),
  (iibmp_id, 'SE',   3, '14:00', '16:00', 120, true),
  (iibmp_id, 'SE',   3, '16:00', '17:30',  90, false)
ON CONFLICT DO NOTHING;

-- Thursday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iibmp_id, 'DBMS', 4, '10:00', '11:30',  90, false),
  (iibmp_id, 'OOPJ', 4, '11:30', '13:00',  90, false),
  (iibmp_id, 'SE',   4, '14:00', '15:30',  90, false),
  (iibmp_id, 'OOPJ', 4, '15:30', '17:30', 120, true)
ON CONFLICT DO NOTHING;

-- Friday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iibmp_id, 'DM',              5, '10:00', '11:30', 90, false),
  (iibmp_id, 'COA',             5, '11:30', '13:00', 90, false),
  (iibmp_id, 'German Language', 5, '14:00', '16:00', 120, false)
ON CONFLICT DO NOTHING;

-- ---------------------------------------------------------------
-- IDDMP TIMETABLE
-- ---------------------------------------------------------------

-- Monday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'DBMS', 1, '10:00', '12:00', 120, true),
  (iddmp_id, 'DBMS', 1, '14:00', '15:30',  90, false),
  (iddmp_id, 'OOPJ', 1, '15:30', '17:00',  90, false)
ON CONFLICT DO NOTHING;

-- Tuesday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'SD',   2, '10:00', '12:00', 120, true),
  (iddmp_id, 'I&E',  2, '14:00', '15:00',  60, false),
  (iddmp_id, 'DM',   2, '15:30', '17:00',  90, false)
ON CONFLICT DO NOTHING;

-- Wednesday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'ES',   3, '10:00', '11:30',  90, false),
  (iddmp_id, 'I&E',  3, '11:30', '12:30',  60, false),
  (iddmp_id, 'SE',   3, '14:00', '16:00', 120, true)
ON CONFLICT DO NOTHING;

-- Thursday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'COA',  4, '10:00', '11:30',  90, false),
  (iddmp_id, 'OOPJ', 4, '11:30', '13:00',  90, false),
  (iddmp_id, 'SE',   4, '14:00', '15:30',  90, false),
  (iddmp_id, 'OOPJ', 4, '15:30', '17:30', 120, true)
ON CONFLICT DO NOTHING;

-- Friday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'SE',   5, '10:00', '11:30', 90, false),
  (iddmp_id, 'COA',  5, '11:30', '13:00', 90, false),
  (iddmp_id, 'DM',   5, '14:00', '15:30', 90, false),
  (iddmp_id, 'DBMS', 5, '15:30', '17:00', 90, false)
ON CONFLICT DO NOTHING;

-- Saturday
INSERT INTO public.timetable_entries
  (section_id, subject_name, day_of_week, start_time, end_time, duration_minutes, is_lab)
VALUES
  (iddmp_id, 'ES',   6, '10:00', '11:30', 90, false)
ON CONFLICT DO NOTHING;

END $$;
