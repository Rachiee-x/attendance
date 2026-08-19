-- ================================================================
-- SEED ONLY — Run this in Supabase SQL Editor
-- ================================================================

-- Sections
INSERT INTO public.sections (name) VALUES ('IIBMP'), ('IDDMP')
ON CONFLICT (name) DO NOTHING;

-- Timetable
DO $$
DECLARE
  iibmp UUID;
  iddmp UUID;
BEGIN
  SELECT id INTO iibmp FROM public.sections WHERE name = 'IIBMP';
  SELECT id INTO iddmp FROM public.sections WHERE name = 'IDDMP';

  -- IIBMP Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           1,'10:00','12:00',120,true),
    (iibmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- IIBMP Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'German Language',2,'10:00','12:00',120,true),
    (iibmp,'I&E',            2,'14:00','15:00', 60,false),
    (iibmp,'DM',             2,'15:30','17:00', 90,false);
  -- IIBMP Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'COA',            3,'10:00','11:30', 90,false),
    (iibmp,'I&E',            3,'11:30','12:30', 60,false),
    (iibmp,'SE',             3,'14:00','16:00',120,true),
    (iibmp,'SE',             3,'16:00','17:30', 90,false);
  -- IIBMP Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           4,'10:00','11:30', 90,false),
    (iibmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iibmp,'SE',             4,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           4,'15:30','17:30',120,true);
  -- IIBMP Friday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DM',             5,'10:00','11:30', 90,false),
    (iibmp,'COA',            5,'11:30','13:00', 90,false),
    (iibmp,'German Language',5,'14:00','16:00',120,false);

  -- IDDMP Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'DBMS',           1,'10:00','12:00',120,true),
    (iddmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- IDDMP Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'SD',             2,'10:00','12:00',120,true),
    (iddmp,'I&E',            2,'14:00','15:00', 60,false),
    (iddmp,'DM',             2,'15:30','17:00', 90,false);
  -- IDDMP Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'ES',             3,'10:00','11:30', 90,false),
    (iddmp,'I&E',            3,'11:30','12:30', 60,false),
    (iddmp,'SE',             3,'14:00','16:00',120,true);
  -- IDDMP Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'COA',            4,'10:00','11:30', 90,false),
    (iddmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iddmp,'SE',             4,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           4,'15:30','17:30',120,true);
  -- IDDMP Friday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'SE',             5,'10:00','11:30', 90,false),
    (iddmp,'COA',            5,'11:30','13:00', 90,false),
    (iddmp,'DM',             5,'14:00','15:30', 90,false),
    (iddmp,'DBMS',           5,'15:30','17:00', 90,false);
  -- IDDMP Saturday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'ES',             6,'10:00','11:30', 90,false);
END $$;

-- Verify
SELECT 'sections' AS tbl, count(*) FROM public.sections
UNION ALL
SELECT 'timetable_entries', count(*) FROM public.timetable_entries;
