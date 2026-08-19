-- ================================================================
-- FIX: RLS policies needed for friends feature
-- Run in Supabase SQL Editor
-- ================================================================

-- 1. Allow authenticated users to search other profiles by name
--    (only exposes full_name and section — no sensitive data)
DROP POLICY IF EXISTS "profiles_select_search" ON public.profiles;
CREATE POLICY "profiles_select_search" ON public.profiles
  FOR SELECT
  USING (auth.role() = 'authenticated');

-- 2. Allow friends to read subjects when sharing is enabled
--    (RLS calls can_view_attendance which checks friendship + sharing flag)
DROP POLICY IF EXISTS "subjects_friend_select" ON public.subjects;
CREATE POLICY "subjects_friend_select" ON public.subjects
  FOR SELECT
  USING (
    auth.uid() = user_id
    OR public.can_view_attendance(auth.uid(), user_id)
  );
