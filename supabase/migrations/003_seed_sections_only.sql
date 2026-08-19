-- Run this in Supabase SQL Editor to seed sections and timetable
-- (Runs as superuser, bypasses RLS)

INSERT INTO public.sections (name) VALUES
  ('IIBMP'),
  ('IDDMP')
ON CONFLICT (name) DO NOTHING;
