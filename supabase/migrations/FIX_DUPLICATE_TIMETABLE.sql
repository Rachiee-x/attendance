-- ================================================================
-- FIX: Remove duplicate timetable entries, keep one per slot
-- ================================================================

-- Delete all timetable entries and re-insert clean
DELETE FROM public.timetable_entries;

-- Re-insert clean data
DO $$
DECLARE
  iibmp UUID;
  iddmp UUID;
BEGIN
  SELECT id INTO iibmp FROM public.sections WHERE name = 'IIBMP';
  SELECT id INTO iddmp FROM public.sections WHERE name = 'IDDMP';

  -- ── IIBMP ──────────────────────────────────────────────────
  -- Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           1,'10:00','12:00',120,true ),
    (iibmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'German Language',2,'10:00','12:00',120,true ),
    (iibmp,'I&E',            2,'14:00','15:00', 60,false),
    (iibmp,'DM',             2,'15:30','17:00', 90,false);
  -- Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'COA',            3,'10:00','11:30', 90,false),
    (iibmp,'I&E',            3,'11:30','12:30', 60,false),
    (iibmp,'SE',             3,'14:00','16:00',120,true ),
    (iibmp,'SE',             3,'16:00','17:30', 90,false);
  -- Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           4,'10:00','11:30', 90,false),
    (iibmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iibmp,'SE',             4,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           4,'15:30','17:30',120,true );
  -- Friday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DM',             5,'10:00','11:30', 90,false),
    (iibmp,'COA',            5,'11:30','13:00', 90,false),
    (iibmp,'German Language',5,'14:00','16:00',120,false);

  -- ── IDDMP ──────────────────────────────────────────────────
  -- Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'DBMS',           1,'10:00','12:00',120,true ),
    (iddmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'SD',             2,'10:00','12:00',120,true ),
    (iddmp,'I&E',            2,'14:00','15:00', 60,false),
    (iddmp,'DM',             2,'15:30','17:00', 90,false);
  -- Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'ES',             3,'10:00','11:30', 90,false),
    (iddmp,'I&E',            3,'11:30','12:30', 60,false),
    (iddmp,'SE',             3,'14:00','16:00',120,true );
  -- Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'COA',            4,'10:00','11:30', 90,false),
    (iddmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iddmp,'SE',             4,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           4,'15:30','17:30',120,true );
  -- Friday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'SE',             5,'10:00','11:30', 90,false),
    (iddmp,'COA',            5,'11:30','13:00', 90,false),
    (iddmp,'DM',             5,'14:00','15:30', 90,false),
    (iddmp,'DBMS',           5,'15:30','17:00', 90,false);
  -- Saturday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'ES',             6,'10:00','11:30', 90,false);

END $$;

-- Verify counts per section
SELECT
  s.name                                        AS section,
  COUNT(*)                                      AS total_slots,
  SUM(CASE WHEN te.is_lab THEN 1 ELSE 0 END)   AS lab_slots,
  SUM(CASE WHEN NOT te.is_lab THEN 1 ELSE 0 END) AS lecture_slots
FROM public.timetable_entries te
JOIN public.sections s ON s.id = te.section_id
GROUP BY s.name
ORDER BY s.name;
