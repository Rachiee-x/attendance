-- Reset onboarding for all users who have no subjects yet
-- This forces them through the section picker again, which will auto-create subjects
UPDATE public.profiles
SET onboarding_completed = false
WHERE id IN (
  SELECT p.id
  FROM public.profiles p
  LEFT JOIN public.subjects s ON s.user_id = p.id
  WHERE p.onboarding_completed = true
  AND s.id IS NULL
);
