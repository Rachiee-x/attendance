-- Disable email confirmation requirement
-- Run in Supabase SQL Editor
UPDATE auth.config
SET confirm_email_identity = false
WHERE id = 1;
