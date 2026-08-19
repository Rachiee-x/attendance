-- ================================================================
-- ATTENDANCE APP — FULL SUPABASE SCHEMA + SEED
-- Apply this entire file in: Supabase Dashboard → SQL Editor → Run
-- ================================================================

-- ----------------------------------------------------------------
-- EXTENSIONS
-- ----------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ================================================================
-- TABLE: sections
-- ================================================================
CREATE TABLE IF NOT EXISTS public.sections (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name       TEXT UNIQUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ================================================================
-- TABLE: profiles  (1-to-1 with auth.users)
-- ================================================================
CREATE TABLE IF NOT EXISTS public.profiles (
  id                         UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name                  TEXT,
  section_id                 UUID REFERENCES public.sections(id),
  onboarding_completed       BOOLEAN DEFAULT false,
  attendance_sharing_enabled BOOLEAN DEFAULT true,
  created_at                 TIMESTAMPTZ DEFAULT now(),
  updated_at                 TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_profiles_section_id ON public.profiles(section_id);

-- Auto-create profile row when a user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ================================================================
-- TABLE: user_roles
-- ================================================================
CREATE TABLE IF NOT EXISTS public.user_roles (
  user_id    UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role       TEXT NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'admin')),
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Auto-assign 'student' role on signup
CREATE OR REPLACE FUNCTION public.handle_new_user_role()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.user_roles (user_id, role)
  VALUES (NEW.id, 'student')
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_role ON auth.users;
CREATE TRIGGER on_auth_user_role
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user_role();

-- ================================================================
-- FUNCTION: is_admin()
-- ================================================================
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid() AND role = 'admin'
  );
$$;

-- ================================================================
-- TABLE: subjects
-- ================================================================
CREATE TABLE IF NOT EXISTS public.subjects (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  section_id UUID REFERENCES public.sections(id) ON DELETE CASCADE,
  user_id    UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  code       TEXT,
  is_lab     BOOLEAN DEFAULT false,
  attended   INTEGER NOT NULL DEFAULT 0 CHECK (attended >= 0),
  conducted  INTEGER NOT NULL DEFAULT 0 CHECK (conducted >= 0),
  active     BOOLEAN DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT uq_user_subject     UNIQUE (user_id, name),
  CONSTRAINT chk_attended_le_con CHECK (attended <= conducted)
);

CREATE INDEX IF NOT EXISTS idx_subjects_section_id ON public.subjects(section_id);
CREATE INDEX IF NOT EXISTS idx_subjects_user_id    ON public.subjects(user_id);

-- ================================================================
-- TABLE: timetable_entries
-- ================================================================
CREATE TABLE IF NOT EXISTS public.timetable_entries (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  section_id       UUID NOT NULL REFERENCES public.sections(id) ON DELETE CASCADE,
  subject_name     TEXT NOT NULL,
  day_of_week      INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
  start_time       TIME NOT NULL,
  end_time         TIME NOT NULL,
  duration_minutes INTEGER CHECK (duration_minutes > 0),
  is_lab           BOOLEAN DEFAULT false,
  room             TEXT,
  active           BOOLEAN DEFAULT true,
  created_at       TIMESTAMPTZ DEFAULT now(),
  updated_at       TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT chk_end_after_start CHECK (end_time > start_time)
);

CREATE INDEX IF NOT EXISTS idx_timetable_section ON public.timetable_entries(section_id);
CREATE INDEX IF NOT EXISTS idx_timetable_day     ON public.timetable_entries(day_of_week);

-- ================================================================
-- TABLE: previous_attendance
-- ================================================================
CREATE TABLE IF NOT EXISTS public.previous_attendance (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id      UUID NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  conducted_units NUMERIC NOT NULL DEFAULT 0 CHECK (conducted_units >= 0),
  attended_units  NUMERIC NOT NULL DEFAULT 0 CHECK (attended_units >= 0),
  created_at      TIMESTAMPTZ DEFAULT now(),
  updated_at      TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT uq_prev_att     UNIQUE (user_id, subject_id),
  CONSTRAINT chk_prev_att_le CHECK (attended_units <= conducted_units)
);

CREATE INDEX IF NOT EXISTS idx_prev_att_user    ON public.previous_attendance(user_id);
CREATE INDEX IF NOT EXISTS idx_prev_att_subject ON public.previous_attendance(subject_id);

-- ================================================================
-- TABLE: attendance_records
-- ================================================================
CREATE TABLE IF NOT EXISTS public.attendance_records (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id         UUID NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  timetable_entry_id UUID REFERENCES public.timetable_entries(id),
  class_date         DATE NOT NULL,
  status             TEXT NOT NULL CHECK (status IN ('present', 'absent')),
  attendance_units   NUMERIC NOT NULL DEFAULT 1 CHECK (attendance_units > 0),
  created_at         TIMESTAMPTZ DEFAULT now(),
  updated_at         TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT uq_att_record UNIQUE (user_id, subject_id, timetable_entry_id, class_date)
);

CREATE INDEX IF NOT EXISTS idx_att_user    ON public.attendance_records(user_id);
CREATE INDEX IF NOT EXISTS idx_att_subject ON public.attendance_records(subject_id);
CREATE INDEX IF NOT EXISTS idx_att_date    ON public.attendance_records(class_date);

-- ================================================================
-- TABLE: friend_requests
-- ================================================================
CREATE TABLE IF NOT EXISTS public.friend_requests (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id   UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  receiver_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  status      TEXT NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending','accepted','rejected','cancelled')),
  created_at  TIMESTAMPTZ DEFAULT now(),
  updated_at  TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT chk_no_self_request CHECK (sender_id <> receiver_id),
  CONSTRAINT uq_friend_request   UNIQUE (sender_id, receiver_id)
);

CREATE INDEX IF NOT EXISTS idx_fr_sender   ON public.friend_requests(sender_id);
CREATE INDEX IF NOT EXISTS idx_fr_receiver ON public.friend_requests(receiver_id);

-- ================================================================
-- TABLE: friendships
-- ================================================================
CREATE TABLE IF NOT EXISTS public.friendships (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  friend_id  UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT chk_no_self_friend CHECK (user_id <> friend_id)
);

-- Expression-based unique index (prevents A↔B and B↔A duplicates)
CREATE UNIQUE INDEX IF NOT EXISTS uq_friendship
  ON public.friendships (
    LEAST(user_id::text,   friend_id::text),
    GREATEST(user_id::text, friend_id::text)
  );

CREATE INDEX IF NOT EXISTS idx_fs_user   ON public.friendships(user_id);
CREATE INDEX IF NOT EXISTS idx_fs_friend ON public.friendships(friend_id);

-- ================================================================
-- FUNCTIONS: security helpers
-- ================================================================

CREATE OR REPLACE FUNCTION public.is_friend(user_a UUID, user_b UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.friendships
    WHERE (user_id = user_a AND friend_id = user_b)
       OR (user_id = user_b AND friend_id = user_a)
  );
$$;

CREATE OR REPLACE FUNCTION public.can_view_attendance(viewer_id UUID, target_id UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  sharing_on BOOLEAN;
BEGIN
  IF viewer_id = target_id THEN RETURN TRUE; END IF;
  IF public.is_admin() THEN RETURN TRUE; END IF;
  SELECT attendance_sharing_enabled INTO sharing_on
    FROM public.profiles WHERE id = target_id;
  IF NOT COALESCE(sharing_on, true) THEN RETURN FALSE; END IF;
  RETURN public.is_friend(viewer_id, target_id);
END;
$$;

-- ================================================================
-- VIEW: student_subject_attendance
-- ================================================================
CREATE OR REPLACE VIEW public.student_subject_attendance AS
SELECT
  s.user_id,
  pr.section_id,
  s.id                                                             AS subject_id,
  s.name                                                           AS subject_name,
  COALESCE(pa.conducted_units, 0)                                  AS previous_conducted,
  COALESCE(pa.attended_units,  0)                                  AS previous_attended,
  COALESCE(SUM(ar.attendance_units), 0)                            AS current_conducted,
  COALESCE(SUM(CASE WHEN ar.status = 'present' THEN ar.attendance_units ELSE 0 END), 0)
                                                                   AS current_attended,
  COALESCE(pa.conducted_units, 0) + COALESCE(SUM(ar.attendance_units), 0)
                                                                   AS total_conducted,
  COALESCE(pa.attended_units, 0)  + COALESCE(SUM(CASE WHEN ar.status = 'present' THEN ar.attendance_units ELSE 0 END), 0)
                                                                   AS total_attended,
  CASE
    WHEN COALESCE(pa.conducted_units, 0) + COALESCE(SUM(ar.attendance_units), 0) = 0
    THEN 100.0
    ELSE ROUND(
      (COALESCE(pa.attended_units, 0) + COALESCE(SUM(CASE WHEN ar.status = 'present' THEN ar.attendance_units ELSE 0 END), 0))::NUMERIC
      /
      (COALESCE(pa.conducted_units, 0) + COALESCE(SUM(ar.attendance_units), 0))::NUMERIC
      * 100, 2)
  END                                                              AS attendance_percentage
FROM      public.subjects            s
JOIN      public.profiles            pr ON pr.id = s.user_id
LEFT JOIN public.previous_attendance pa ON pa.user_id = s.user_id AND pa.subject_id = s.id
LEFT JOIN public.attendance_records  ar ON ar.user_id = s.user_id AND ar.subject_id = s.id
WHERE     s.user_id IS NOT NULL
GROUP BY  s.id, s.user_id, s.name, pr.section_id, pa.conducted_units, pa.attended_units;

-- ================================================================
-- FUNCTION: bunk_calculator(user_id, subject_id, target%)
-- ================================================================
CREATE OR REPLACE FUNCTION public.bunk_calculator(
  p_user_id    UUID,
  p_subject_id UUID,
  p_target     NUMERIC DEFAULT 75
)
RETURNS TABLE (
  total_conducted    NUMERIC,
  total_attended     NUMERIC,
  current_percentage NUMERIC,
  classes_can_bunk   NUMERIC,
  classes_needed     NUMERIC
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_conducted NUMERIC;
  v_attended  NUMERIC;
  v_pct       NUMERIC;
  v_bunk      NUMERIC;
  v_need      NUMERIC;
BEGIN
  SELECT
    COALESCE(pa.conducted_units, 0) + COALESCE(SUM(ar.attendance_units), 0),
    COALESCE(pa.attended_units,  0) + COALESCE(SUM(CASE WHEN ar.status = 'present' THEN ar.attendance_units ELSE 0 END), 0)
  INTO v_conducted, v_attended
  FROM public.subjects s
  LEFT JOIN public.previous_attendance pa
         ON pa.user_id = p_user_id AND pa.subject_id = p_subject_id
  LEFT JOIN public.attendance_records ar
         ON ar.user_id = p_user_id AND ar.subject_id = p_subject_id
  WHERE s.id = p_subject_id AND s.user_id = p_user_id
  GROUP BY pa.conducted_units, pa.attended_units;

  v_conducted := COALESCE(v_conducted, 0);
  v_attended  := COALESCE(v_attended,  0);

  IF v_conducted = 0 THEN
    v_pct := 100; v_bunk := 0; v_need := 0;
  ELSE
    v_pct  := ROUND(v_attended / v_conducted * 100, 2);
    v_bunk := GREATEST(0, FLOOR(v_attended / (p_target / 100) - v_conducted));
    IF v_pct >= p_target THEN
      v_need := 0;
    ELSE
      v_need := CEIL(((p_target / 100) * v_conducted - v_attended) / (1 - p_target / 100));
    END IF;
  END IF;

  RETURN QUERY SELECT v_conducted, v_attended, v_pct, v_bunk, v_need;
END;
$$;

-- ================================================================
-- ROW LEVEL SECURITY
-- ================================================================

-- profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "profiles_select_own"  ON public.profiles;
DROP POLICY IF EXISTS "profiles_insert_own"  ON public.profiles;
DROP POLICY IF EXISTS "profiles_update_own"  ON public.profiles;
DROP POLICY IF EXISTS "profiles_delete_own"  ON public.profiles;
CREATE POLICY "profiles_select_own"  ON public.profiles FOR SELECT USING (auth.uid() = id OR public.is_admin());
CREATE POLICY "profiles_insert_own"  ON public.profiles FOR INSERT WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_update_own"  ON public.profiles FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);
CREATE POLICY "profiles_delete_own"  ON public.profiles FOR DELETE USING (auth.uid() = id OR public.is_admin());

-- user_roles
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "user_roles_select_own"    ON public.user_roles;
DROP POLICY IF EXISTS "user_roles_insert_admin"  ON public.user_roles;
DROP POLICY IF EXISTS "user_roles_update_admin"  ON public.user_roles;
DROP POLICY IF EXISTS "user_roles_delete_admin"  ON public.user_roles;
CREATE POLICY "user_roles_select_own"    ON public.user_roles FOR SELECT USING (auth.uid() = user_id OR public.is_admin());
CREATE POLICY "user_roles_insert_admin"  ON public.user_roles FOR INSERT WITH CHECK (public.is_admin());
CREATE POLICY "user_roles_update_admin"  ON public.user_roles FOR UPDATE USING (public.is_admin());
CREATE POLICY "user_roles_delete_admin"  ON public.user_roles FOR DELETE USING (public.is_admin());

-- sections
ALTER TABLE public.sections ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "sections_select_auth"  ON public.sections;
DROP POLICY IF EXISTS "sections_write_admin"  ON public.sections;
CREATE POLICY "sections_select_auth"  ON public.sections FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "sections_write_admin"  ON public.sections FOR ALL    USING (public.is_admin());

-- subjects
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "subjects_own_all"    ON public.subjects;
DROP POLICY IF EXISTS "subjects_admin_all"  ON public.subjects;
CREATE POLICY "subjects_own_all"    ON public.subjects FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "subjects_admin_all"  ON public.subjects FOR ALL USING (public.is_admin());

-- timetable_entries
ALTER TABLE public.timetable_entries ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "timetable_select_auth"  ON public.timetable_entries;
DROP POLICY IF EXISTS "timetable_write_admin"  ON public.timetable_entries;
CREATE POLICY "timetable_select_auth"  ON public.timetable_entries FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "timetable_write_admin"  ON public.timetable_entries FOR ALL    USING (public.is_admin());

-- previous_attendance
ALTER TABLE public.previous_attendance ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "prev_att_own_all"        ON public.previous_attendance;
DROP POLICY IF EXISTS "prev_att_friend_select"  ON public.previous_attendance;
CREATE POLICY "prev_att_own_all"        ON public.previous_attendance FOR ALL    USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "prev_att_friend_select"  ON public.previous_attendance FOR SELECT USING (public.can_view_attendance(auth.uid(), user_id));

-- attendance_records
ALTER TABLE public.attendance_records ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "att_records_own_all"        ON public.attendance_records;
DROP POLICY IF EXISTS "att_records_friend_select"  ON public.attendance_records;
CREATE POLICY "att_records_own_all"        ON public.attendance_records FOR ALL    USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "att_records_friend_select"  ON public.attendance_records FOR SELECT USING (public.can_view_attendance(auth.uid(), user_id));

-- friend_requests
ALTER TABLE public.friend_requests ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "fr_select_involved"             ON public.friend_requests;
DROP POLICY IF EXISTS "fr_insert_sender"               ON public.friend_requests;
DROP POLICY IF EXISTS "fr_update_receiver_or_sender"   ON public.friend_requests;
DROP POLICY IF EXISTS "fr_delete_involved"             ON public.friend_requests;
CREATE POLICY "fr_select_involved"            ON public.friend_requests FOR SELECT USING (auth.uid() = sender_id OR auth.uid() = receiver_id);
CREATE POLICY "fr_insert_sender"              ON public.friend_requests FOR INSERT WITH CHECK (auth.uid() = sender_id);
CREATE POLICY "fr_update_receiver_or_sender"  ON public.friend_requests FOR UPDATE USING (auth.uid() = sender_id OR auth.uid() = receiver_id);
CREATE POLICY "fr_delete_involved"            ON public.friend_requests FOR DELETE USING (auth.uid() = sender_id OR auth.uid() = receiver_id);

-- friendships
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "fs_select_involved"  ON public.friendships;
DROP POLICY IF EXISTS "fs_insert_involved"  ON public.friendships;
DROP POLICY IF EXISTS "fs_delete_involved"  ON public.friendships;
CREATE POLICY "fs_select_involved"  ON public.friendships FOR SELECT USING (auth.uid() = user_id OR auth.uid() = friend_id);
CREATE POLICY "fs_insert_involved"  ON public.friendships FOR INSERT WITH CHECK (auth.uid() = user_id OR auth.uid() = friend_id);
CREATE POLICY "fs_delete_involved"  ON public.friendships FOR DELETE USING (auth.uid() = user_id OR auth.uid() = friend_id);

-- ================================================================
-- SEED: sections
-- ================================================================
INSERT INTO public.sections (name) VALUES
  ('IIBMP'),
  ('IDDMP')
ON CONFLICT (name) DO NOTHING;

-- ================================================================
-- SEED: timetable_entries
-- ================================================================
DO $$
DECLARE
  iibmp UUID;
  iddmp UUID;
BEGIN
  SELECT id INTO iibmp FROM public.sections WHERE name = 'IIBMP';
  SELECT id INTO iddmp FROM public.sections WHERE name = 'IDDMP';

  -- ── IIBMP ──────────────────────────────────────────────────────
  -- Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           1,'10:00','12:00',120,true),
    (iibmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'German Language',2,'10:00','12:00',120,true),
    (iibmp,'I&E',            2,'14:00','15:00', 60,false),
    (iibmp,'DM',             2,'15:30','17:00', 90,false);
  -- Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'COA',            3,'10:00','11:30', 90,false),
    (iibmp,'I&E',            3,'11:30','12:30', 60,false),
    (iibmp,'SE',             3,'14:00','16:00',120,true),
    (iibmp,'SE',             3,'16:00','17:30', 90,false);
  -- Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DBMS',           4,'10:00','11:30', 90,false),
    (iibmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iibmp,'SE',             4,'14:00','15:30', 90,false),
    (iibmp,'OOPJ',           4,'15:30','17:30',120,true);
  -- Friday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iibmp,'DM',             5,'10:00','11:30', 90,false),
    (iibmp,'COA',            5,'11:30','13:00', 90,false),
    (iibmp,'German Language',5,'14:00','16:00',120,false);

  -- ── IDDMP ──────────────────────────────────────────────────────
  -- Monday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'DBMS',           1,'10:00','12:00',120,true),
    (iddmp,'DBMS',           1,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           1,'15:30','17:00', 90,false);
  -- Tuesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'SD',             2,'10:00','12:00',120,true),
    (iddmp,'I&E',            2,'14:00','15:00', 60,false),
    (iddmp,'DM',             2,'15:30','17:00', 90,false);
  -- Wednesday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'ES',             3,'10:00','11:30', 90,false),
    (iddmp,'I&E',            3,'11:30','12:30', 60,false),
    (iddmp,'SE',             3,'14:00','16:00',120,true);
  -- Thursday
  INSERT INTO public.timetable_entries (section_id,subject_name,day_of_week,start_time,end_time,duration_minutes,is_lab) VALUES
    (iddmp,'COA',            4,'10:00','11:30', 90,false),
    (iddmp,'OOPJ',           4,'11:30','13:00', 90,false),
    (iddmp,'SE',             4,'14:00','15:30', 90,false),
    (iddmp,'OOPJ',           4,'15:30','17:30',120,true);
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
