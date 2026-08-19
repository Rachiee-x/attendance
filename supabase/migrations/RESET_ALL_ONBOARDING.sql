-- Reset ALL users back to onboarding so they go through the new 2-step flow
-- (name + section → previous attendance)
UPDATE public.profiles SET onboarding_completed = false;

-- Also clear any previously auto-created subjects so they get re-created cleanly
DELETE FROM public.subjects;

-- Also clear previous_attendance so there are no stale rows
DELETE FROM public.previous_attendance;

-- Verify
SELECT id, full_name, section_id, onboarding_completed FROM public.profiles;
