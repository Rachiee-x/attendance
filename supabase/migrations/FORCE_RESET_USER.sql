-- Force reset specific user
UPDATE public.profiles 
SET onboarding_completed = false
WHERE id = '587106f6-3268-4bcc-9fdc-814711bb3072';

-- Confirm
SELECT id, full_name, onboarding_completed FROM public.profiles;
